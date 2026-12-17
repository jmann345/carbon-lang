// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/template/template_constraint.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/template/template_constraint.carbon

// A dependent method call through a `template constraint` binding lowers as an
// ordinary call to the type's own method: a satisfied conversion adds no
// witnesses, so nothing under toolchain/lower/ changes (fork decision F-010 /
// SC-1, fork/structural/plan.md §1.E; the merging.carbon `InitAndCallF`
// precedent).

// --- call_method.carbon
library "[[@TEST_NAME]]";

template constraint HasGet {
  fn Get(self) -> i32;
}

class StructuralOnly {
  fn Get(unused self) -> i32 { return 42; }
}

fn CallGet[template T: HasGet](x: T) -> i32 { return x.Get(); }

fn Run() -> i32 {
  let s: StructuralOnly = {};
  return CallGet(s);
}

// --- compound_nongeneric.carbon
library "[[@TEST_NAME]]";

// Compound access through a requirement in a non-generic function is not
// template-dependent and lowers to a call of the type's own method (D-SC-20;
// fill round 1, fix 2; fill round 2, review finding F3).
template constraint HasGet {
  fn Get(self) -> i32;
}

class C {
  fn Get(unused self) -> i32 { return 42; }
}

fn Run() -> i32 {
  let c: C = {};
  return c.(HasGet.Get)();
}


// --- impl_member_alias.carbon
library "[[@TEST_NAME]]";

// An impl member named through a satisfying type, `(C as HasGet).Get`, is the
// type's own method, so the impl needs no thunk and lowers like an alias of
// `C.Get`. Spelled as the requirement itself, `HasGet.Get`, it is rejected at
// the impl (fill round 3, review finding BLOCKER-1: that spelling passed check
// and crashed in the mangler; check/testdata/named_constraint/
// fail_template_constraint_requirement_call.carbon, `fail_impl_member_alias`).
template constraint HasGet {
  fn Get(self) -> i32;
}

interface I {
  fn F(self) -> i32;
}

class C {
  fn Get(unused self) -> i32 { return 4; }
}

impl C as I {
  alias F = (C as HasGet).Get;
}

fn Run() -> i32 {
  let c: C = {};
  return c.(I.F)();
}

// --- requirement_through_type_as_value.carbon
library "[[@TEST_NAME]]";

// A requirement named through a type that satisfies it is that type's own
// member (D-SC-4), a value like any function: `Take(C.(HasN.N))` lowers as
// `Take(C.N)`, in a template too. Named with no such type, it is rejected (fill
// round 4, review finding BLOCKER-1; check/testdata/named_constraint/
// fail_template_constraint_requirement_call.carbon, `fail_requirement_as_value`).
template constraint HasN {
  fn N() -> i32;
}

class C {
  fn N() -> i32 { return 5; }
}

fn Take[T: type](unused f: T) -> i32 { return 1; }

fn Dependent[template T: HasN](unused x: T) -> i32 { return Take(T.N); }

fn Run() -> i32 {
  let c: C = {};
  return Take(C.(HasN.N)) + Take((C as HasN).N) + Dependent(c);
}


// --- requirement_through_template_instantiation.carbon
library "[[@TEST_NAME]]";

// The templates of requirement-call
// `fail_requirement_through_template_instantiation`, instantiated with a class
// that satisfies the constraints: `T.N` and `T.Get` are the class's own
// functions (D-SC-4), values like any function (fill round 5, review 1 finding
// BLOCKER-1). `Nested` and `IfTuple` are left out: with any function value,
// `Take(((C.N, 1), 2))` fails LLVM's module verifier (lower/lower.cpp:48) and
// `Take(if true then (C.N, 1) else (C.N, 2))` aborts in `BranchWithArg`, on
// trunk 0bdce60a5 too.
template constraint HasN {
  fn N() -> i32;
}

template constraint HasGet {
  fn Get(self) -> i32;
}

class C {
  fn N() -> i32 { return 5; }
  fn Get(unused self) -> i32 { return 6; }
}

fn Take[T: type](unused f: T) -> i32 { return 1; }

fn Tuple(template T: type) -> i32 { return Take((T.N, 1)); }

fn Struct(template T: type) -> i32 { return Take({.f = T.N}); }

fn LetTuple(template T: type) -> i32 {
  let t: (typeof(T.N), i32) = (T.N, 1);
  return Take(t);
}

fn MethodTuple(template T: type) -> i32 { return Take((T.Get, 1)); }

fn Discard(template T: type) -> i32 {
  T.N;
  (T.N, 1);
  {.a = T.N};
  return 0;
}

class Box(template FT: type) {
  fn F() -> i32 { return Take((FT.N, 1)); }
}

fn Run() -> i32 {
  return Tuple(C) + Struct(C) + LetTuple(C) + MethodTuple(C) + Discard(C) +
         Box(C).F();
}

// --- requirement_typeof.carbon
library "[[@TEST_NAME]]";

// `typeof` of a requirement named with no self type is a concrete type with no
// values, lowered as an empty struct (D-SC-20 as amended at fill round 5,
// review 1 finding BLOCKER-2 and review 2 finding BLOCKER-1: a parameter of
// the `.Self`-symbolic type aborted lowering), as upstream's `typeof(I.F)` is.
// `typeof(C.(HasN.N))` is `C.N`'s own function type (D-SC-4).
template constraint HasN {
  fn N() -> i32;
}

template constraint Has(X: type) {
  fn N() -> X;
}

interface Z {
  fn F() -> i32;
}

interface I {
  fn F();
}

class C {
  fn N() -> i32 { return 2; }
}

class W {
  var f: typeof(HasN.N);
}

impl typeof(HasN.N) as Z {
  fn F() -> i32 { return 9; }
}

fn Pointer(unused p: typeof(HasN.N)*) -> i32 { return 3; }

fn Wrapped(unused w: W) {}

fn Generic[T: type](unused x: T) -> i32 {
  var unused a: array(typeof(Has(T).N), 0) = ();
  return 4;
}

fn Upstream(unused f: typeof(I.F)) {}

fn Satisfied(unused f: typeof(C.(HasN.N))) -> i32 { return 1; }

fn Run() -> i32 {
  Upstream(I.F);
  return typeof(HasN.N).(Z.F)() + Generic(1) + Satisfied(C.(HasN.N));
}

// --- requirement_typeof_object.carbon
library "[[@TEST_NAME]]";

// An object whose type is or holds a requirement's type: a class field, an
// element of a tuple, struct or array field, a generic class's field. It is
// destroyed by binding its synthesized `Destroy.Op`'s `ref self` to each
// element, which reads no value, so it is not refused (D-SC-20 as amended at
// fill round 6, both reviews' finding MAJOR-1: each use of `W` was refused with
// a dozen copies of `StructuralRequirementUsed`). A `ref` parameter, a `ref
// self` method, a discarded reference and the compound access `C.(w.f)` bind
// or name such an object the same way; reading it as a value is refused
// (requirement-call `fail_requirement_typeof_value`). A value typed by a type
// parameter bound to the requirement's type is an empty value, accepted in a
// checked generic and in a template (`Pass`, `LetValue`; review 1 finding
// MINOR-1).
template constraint HasN {
  fn N() -> i32;
}

template constraint Has(X: type) {
  fn N() -> X;
}

interface Z {
  fn M(ref self) -> i32;
}

impl typeof(HasN.N) as Z {
  fn M(unused ref self) -> i32 { return 4; }
}

class C {
  fn N() -> i32 { return 5; }
}

class W {
  var f: typeof(HasN.N);
  var t: (typeof(HasN.N), i32);
  var s: {.f: typeof(Has(i32).N), .x: i32};
  var a: array(typeof(HasN.N), 2);
  var x: i32;
}

impl W as Core.UnformedInit {}

class Box(T: type) {
  var v: T;
  var k: i32;
}

impl forall [T: type] Box(T) as Core.UnformedInit {}

fn MakeW() -> W {
  returned var w: W;
  w.x = 3;
  return var;
}

fn D[T: Core.Destroy](unused p: T*) -> i32 { return 1; }

fn Ref(unused ref f: typeof(HasN.N)) -> i32 { return 2; }

fn Take[T: type](unused f: T) -> i32 { return 1; }

fn Pass[T: type](p: T*) -> i32 { return Take(*p); }

fn LetValue[template T: type](p: T*) {
  let unused v: T = *p;
}

fn Run() -> i32 {
  var w: W;
  w.x = 3;
  w.f;
  MakeW();
  var b: Box(typeof(HasN.N));
  b.k = MakeW().x;
  LetValue(&w.f);
  return w.x + b.k + D(&w) + Ref(ref w.f) + w.f.(Z.M)() + w.t.0.(Z.M)() +
         Pass(&w.f) + C.(w.f)();
}

// --- require_self_argument.carbon
library "[[@TEST_NAME]]";

// A `require` whose facet type takes `Self` as an argument, accepted since fill
// round 7's checked-phase `Self`, adds nothing to lowering: the calls are to
// the type's own methods and to its impl's (D-SC-10 as amended at fill round 8,
// round 7's review 2 finding MAJOR-2; the check split of the same name in
// named_constraint/template_constraint_require.carbon).
interface Conv(T: type) {
  fn Do(self) -> T;
}

template constraint Has(X: type) {
  fn Get(self) -> X;
}

template constraint ConvSelf {
  require Self impls Conv(Self);
  fn V(self) -> i32;
}

template constraint HasSelf {
  require impls Has(Self);
  fn V(self) -> i32;
}

class C {
  var v: i32;
  fn Get(self) -> C { return {.v = self.v + 1}; }
  fn V(self) -> i32 { return self.v; }
}

impl C as Conv(C) {
  fn Do(self) -> C { return {.v = self.v + 2}; }
}

fn CallDo[template T: ConvSelf](x: T) -> i32 { return x.(Conv(T).Do)().V(); }

fn CallGet[template T: HasSelf](x: T) -> i32 { return x.Get().V(); }

fn Run() -> i32 {
  let c: C = {.v = 1};
  return CallDo(c) + CallGet(c);
}

// --- overload_probe_require.carbon
library "[[@TEST_NAME]]";

// A member of an overload set constrained by a template constraint whose
// requirement signature names `Box(Self)`, with `require impls J`, is probed
// without diagnostics: `C` selects it and `D`, which does not implement `J`,
// selects the next member, so `Run` returns 10 * 2 + 20 - 40 = 0, where the
// swapped selection would return 20 * 2 + 10 - 40 = 10 (D-SC-12; fill round 9,
// round 8's review 1 finding MINOR-2; asymmetric since fill round 10, round 9's
// review 1 finding MINOR-4; the check split `self_facet_in_signature_required`
// in named_constraint/template_constraint.carbon).
interface J {
  fn K(self) -> i32;
}

class Box(T: J) {
  var k: i32;
}

template constraint HasWrap {
  require impls J;
  fn Wrap(self) -> Box(Self);
  fn V(self) -> i32;
}

class C {
  var v: i32;
  impl as J {
    fn K(self) -> i32 { return self.v; }
  }
  fn Wrap(self) -> Box(C) { return {.k = self.v}; }
  fn V(self) -> i32 { return self.v; }
}

class D {
  var v: i32;
  fn Wrap(self) -> i32 { return self.v; }
  fn V(self) -> i32 { return self.v; }
}

overload fn P[template T: HasWrap](unused x: T) -> i32 { return 10; }
overload fn P[T: type](unused x: T) -> i32 { return 20; }

fn Run() -> i32 {
  let c: C = {.v = 3};
  let d: D = {.v = 3};
  return P(c) * 2 + P(d) - 40;
}

// --- checked_caller.carbon
library "[[@TEST_NAME]]";

// W-139: `Caller(C)` calls `CallGet(C)`; both are lowered per specific.
template constraint HasGet {
  fn Get(self) -> i32;
}

fn CallGet[template T: HasGet](x: T) -> i32 { return x.Get(); }

fn Caller[U: type](x: U) -> i32 { return CallGet(x); }

class C {
  var v: i32;
  fn Get(self) -> i32 { return self.v; }
}

fn Run() -> i32 {
  let c: C = {.v = 7};
  return Caller(c);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'call_method.carbon'
// CHECK:STDOUT: source_filename = "call_method.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @StructuralOnly.val = internal constant {} zeroinitializer
// CHECK:STDOUT: @StructuralOnly.val.loc14_28.6 = internal constant {} zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CGet.StructuralOnly.Main(ptr %self) #0 !dbg !12 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 42, !dbg !17
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !19 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_28.2.temp = alloca {}, align 1, !dbg !22
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc14_28.2.temp), !dbg !22
// CHECK:STDOUT:   %CallGet.call = call i32 @_CCallGet.Main.f62a2c791da98824(ptr @StructuralOnly.val.loc14_28.6), !dbg !26
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f40db9d5fe342b25(ptr @StructuralOnly.val), !dbg !22
// CHECK:STDOUT:   ret i32 %CallGet.call, !dbg !29
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CCallGet.Main.f62a2c791da98824(ptr %x) #0 !dbg !30 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %StructuralOnly.Get.call = call i32 @_CGet.StructuralOnly.Main(ptr %x), !dbg !35
// CHECK:STDOUT:   ret i32 %StructuralOnly.Get.call, !dbg !36
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f40db9d5fe342b25(ptr %t) #0 !dbg !39 {
// CHECK:STDOUT:   ret void, !dbg !44
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "call_method.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!6, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.StructuralOnly.Main", scope: null, file: !4, line: 8, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !18)
// CHECK:STDOUT: !13 = !DILocalVariable(arg: 1, scope: !12, type: !7)
// CHECK:STDOUT: !17 = !DILocation(line: 8, column: 32, scope: !12)
// CHECK:STDOUT: !18 = !{!13}
// CHECK:STDOUT: !19 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !4, line: 13, type: !11, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !22 = !DILocation(line: 14, column: 27, scope: !19)
// CHECK:STDOUT: !26 = !DILocation(line: 15, column: 10, scope: !19)
// CHECK:STDOUT: !27 = !{null, !7}
// CHECK:STDOUT: !28 = !DISubroutineType(types: !27)
// CHECK:STDOUT: !29 = !DILocation(line: 15, column: 3, scope: !19)
// CHECK:STDOUT: !30 = distinct !DISubprogram(name: "CallGet", linkageName: "_CCallGet.Main.f62a2c791da98824", scope: null, file: !4, line: 11, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !37)
// CHECK:STDOUT: !31 = !DILocalVariable(arg: 1, scope: !30, type: !7)
// CHECK:STDOUT: !35 = !DILocation(line: 11, column: 54, scope: !30)
// CHECK:STDOUT: !36 = !DILocation(line: 11, column: 47, scope: !30)
// CHECK:STDOUT: !37 = !{!31}
// CHECK:STDOUT: !38 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f40db9d5fe342b25", scope: null, file: !38, line: 36, type: !28, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !45)
// CHECK:STDOUT: !40 = !DILocalVariable(arg: 1, scope: !39, type: !7)
// CHECK:STDOUT: !44 = !DILocation(line: 36, column: 1, scope: !39)
// CHECK:STDOUT: !45 = !{!40}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'compound_nongeneric.carbon'
// CHECK:STDOUT: source_filename = "compound_nongeneric.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val = internal constant {} zeroinitializer
// CHECK:STDOUT: @C.val.loc15_15.6 = internal constant {} zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CGet.C.Main(ptr %self) #0 !dbg !48 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 42, !dbg !53
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !55 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc15_15.2.temp = alloca {}, align 1, !dbg !58
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc15_15.2.temp), !dbg !58
// CHECK:STDOUT:   %C.Get.call = call i32 @_CGet.C.Main(ptr @C.val.loc15_15.6), !dbg !61
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.356af3b6aef18564(ptr @C.val), !dbg !58
// CHECK:STDOUT:   ret i32 %C.Get.call, !dbg !62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.356af3b6aef18564(ptr %t) #0 !dbg !63 {
// CHECK:STDOUT:   ret void, !dbg !68
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!47}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!6, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !27 = !{null, !7}
// CHECK:STDOUT: !28 = !DISubroutineType(types: !27)
// CHECK:STDOUT: !38 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !46 = !DIFile(filename: "compound_nongeneric.carbon", directory: "")
// CHECK:STDOUT: !47 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !46, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !48 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.C.Main", scope: null, file: !46, line: 11, type: !9, spFlags: DISPFlagDefinition, unit: !47, retainedNodes: !54)
// CHECK:STDOUT: !49 = !DILocalVariable(arg: 1, scope: !48, type: !7)
// CHECK:STDOUT: !53 = !DILocation(line: 11, column: 32, scope: !48)
// CHECK:STDOUT: !54 = !{!49}
// CHECK:STDOUT: !55 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !46, line: 14, type: !11, spFlags: DISPFlagDefinition, unit: !47)
// CHECK:STDOUT: !58 = !DILocation(line: 15, column: 14, scope: !55)
// CHECK:STDOUT: !61 = !DILocation(line: 16, column: 10, scope: !55)
// CHECK:STDOUT: !62 = !DILocation(line: 16, column: 3, scope: !55)
// CHECK:STDOUT: !63 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.356af3b6aef18564", scope: null, file: !38, line: 36, type: !28, spFlags: DISPFlagDefinition, unit: !47, retainedNodes: !69)
// CHECK:STDOUT: !64 = !DILocalVariable(arg: 1, scope: !63, type: !7)
// CHECK:STDOUT: !68 = !DILocation(line: 36, column: 1, scope: !63)
// CHECK:STDOUT: !69 = !{!64}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'impl_member_alias.carbon'
// CHECK:STDOUT: source_filename = "impl_member_alias.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val = internal constant {} zeroinitializer
// CHECK:STDOUT: @C.val.loc26_15.6 = internal constant {} zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CGet.C.Main(ptr %self) #0 !dbg !72 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 4, !dbg !77
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !79 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc26_15.2.temp = alloca {}, align 1, !dbg !82
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc26_15.2.temp), !dbg !82
// CHECK:STDOUT:   %C.Get.call = call i32 @_CGet.C.Main(ptr @C.val.loc26_15.6), !dbg !85
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.356af3b6aef18564(ptr @C.val), !dbg !82
// CHECK:STDOUT:   ret i32 %C.Get.call, !dbg !86
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.356af3b6aef18564(ptr %t) #0 !dbg !87 {
// CHECK:STDOUT:   ret void, !dbg !92
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!71}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!6, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !27 = !{null, !7}
// CHECK:STDOUT: !28 = !DISubroutineType(types: !27)
// CHECK:STDOUT: !38 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !70 = !DIFile(filename: "impl_member_alias.carbon", directory: "")
// CHECK:STDOUT: !71 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !70, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !72 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.C.Main", scope: null, file: !70, line: 18, type: !9, spFlags: DISPFlagDefinition, unit: !71, retainedNodes: !78)
// CHECK:STDOUT: !73 = !DILocalVariable(arg: 1, scope: !72, type: !7)
// CHECK:STDOUT: !77 = !DILocation(line: 18, column: 32, scope: !72)
// CHECK:STDOUT: !78 = !{!73}
// CHECK:STDOUT: !79 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !70, line: 25, type: !11, spFlags: DISPFlagDefinition, unit: !71)
// CHECK:STDOUT: !82 = !DILocation(line: 26, column: 14, scope: !79)
// CHECK:STDOUT: !85 = !DILocation(line: 27, column: 10, scope: !79)
// CHECK:STDOUT: !86 = !DILocation(line: 27, column: 3, scope: !79)
// CHECK:STDOUT: !87 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.356af3b6aef18564", scope: null, file: !38, line: 36, type: !28, spFlags: DISPFlagDefinition, unit: !71, retainedNodes: !93)
// CHECK:STDOUT: !88 = !DILocalVariable(arg: 1, scope: !87, type: !7)
// CHECK:STDOUT: !92 = !DILocation(line: 36, column: 1, scope: !87)
// CHECK:STDOUT: !93 = !{!88}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'requirement_through_type_as_value.carbon'
// CHECK:STDOUT: source_filename = "requirement_through_type_as_value.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val = internal constant {} zeroinitializer
// CHECK:STDOUT: @C.val.loc21_15.6 = internal constant {} zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CN.C.Main() #0 !dbg !96 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 5, !dbg !99
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !100 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc21_15.2.temp = alloca {}, align 1, !dbg !103
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc21_15.2.temp), !dbg !103
// CHECK:STDOUT:   %Take.call.loc22_25 = call i32 @_CTake.Main.46f278d30c60e682(), !dbg !106
// CHECK:STDOUT:   %Take.call.loc22_47 = call i32 @_CTake.Main.46f278d30c60e682(), !dbg !107
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc22_27 = add i32 %Take.call.loc22_25, %Take.call.loc22_47, !dbg !106
// CHECK:STDOUT:   %Dependent.call = call i32 @_CDependent.Main.2eb69dd0c58be63c(ptr @C.val.loc21_15.6), !dbg !109
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc22_49 = add i32 %Int.as.AddWith.impl.Op.call.loc22_27, %Dependent.call, !dbg !106
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.356af3b6aef18564(ptr @C.val), !dbg !103
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call.loc22_49, !dbg !110
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CTake.Main.46f278d30c60e682() #0 !dbg !111 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !115
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CDependent.Main.2eb69dd0c58be63c(ptr %x) #0 !dbg !116 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Take.call = call i32 @_CTake.Main.46f278d30c60e682(), !dbg !121
// CHECK:STDOUT:   ret i32 %Take.call, !dbg !122
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.356af3b6aef18564(ptr %t) #0 !dbg !124 {
// CHECK:STDOUT:   ret void, !dbg !129
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CTake.Main.46f278d30c60e682, { 0, 2, 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!95}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!6, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !27 = !{null, !7}
// CHECK:STDOUT: !28 = !DISubroutineType(types: !27)
// CHECK:STDOUT: !38 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !94 = !DIFile(filename: "requirement_through_type_as_value.carbon", directory: "")
// CHECK:STDOUT: !95 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !94, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !96 = distinct !DISubprogram(name: "N", linkageName: "_CN.C.Main", scope: null, file: !94, line: 13, type: !11, spFlags: DISPFlagDefinition, unit: !95)
// CHECK:STDOUT: !99 = !DILocation(line: 13, column: 19, scope: !96)
// CHECK:STDOUT: !100 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !94, line: 20, type: !11, spFlags: DISPFlagDefinition, unit: !95)
// CHECK:STDOUT: !103 = !DILocation(line: 21, column: 14, scope: !100)
// CHECK:STDOUT: !106 = !DILocation(line: 22, column: 10, scope: !100)
// CHECK:STDOUT: !107 = !DILocation(line: 22, column: 29, scope: !100)
// CHECK:STDOUT: !109 = !DILocation(line: 22, column: 51, scope: !100)
// CHECK:STDOUT: !110 = !DILocation(line: 22, column: 3, scope: !100)
// CHECK:STDOUT: !111 = distinct !DISubprogram(name: "Take", linkageName: "_CTake.Main.46f278d30c60e682", scope: null, file: !94, line: 16, type: !11, spFlags: DISPFlagDefinition, unit: !95)
// CHECK:STDOUT: !115 = !DILocation(line: 16, column: 40, scope: !111)
// CHECK:STDOUT: !116 = distinct !DISubprogram(name: "Dependent", linkageName: "_CDependent.Main.2eb69dd0c58be63c", scope: null, file: !94, line: 18, type: !9, spFlags: DISPFlagDefinition, unit: !95, retainedNodes: !123)
// CHECK:STDOUT: !117 = !DILocalVariable(arg: 1, scope: !116, type: !7)
// CHECK:STDOUT: !121 = !DILocation(line: 18, column: 61, scope: !116)
// CHECK:STDOUT: !122 = !DILocation(line: 18, column: 54, scope: !116)
// CHECK:STDOUT: !123 = !{!117}
// CHECK:STDOUT: !124 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.356af3b6aef18564", scope: null, file: !38, line: 36, type: !28, spFlags: DISPFlagDefinition, unit: !95, retainedNodes: !130)
// CHECK:STDOUT: !125 = !DILocalVariable(arg: 1, scope: !124, type: !7)
// CHECK:STDOUT: !129 = !DILocation(line: 36, column: 1, scope: !124)
// CHECK:STDOUT: !130 = !{!125}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'requirement_through_template_instantiation.carbon'
// CHECK:STDOUT: source_filename = "requirement_through_template_instantiation.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @tuple.6f2.9ed = internal constant { {}, {} } zeroinitializer
// CHECK:STDOUT: @tuple.0d9.loc31_38.5 = internal constant { {}, i32 } { {} zeroinitializer, i32 1 }
// CHECK:STDOUT: @tuple.799.515 = internal constant { {}, {} } zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CN.C.Main() #0 !dbg !133 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 5, !dbg !136
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CGet.C.Main(ptr %self) #0 !dbg !137 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 6, !dbg !142
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !144 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Tuple.call = call i32 @_CTuple.Main.9522ff908e97e267(), !dbg !147
// CHECK:STDOUT:   %Struct.call = call i32 @_CStruct.Main.9522ff908e97e267(), !dbg !148
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc49_19 = add i32 %Tuple.call, %Struct.call, !dbg !147
// CHECK:STDOUT:   %LetTuple.call = call i32 @_CLetTuple.Main.9522ff908e97e267(), !dbg !149
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc49_31 = add i32 %Int.as.AddWith.impl.Op.call.loc49_19, %LetTuple.call, !dbg !147
// CHECK:STDOUT:   %MethodTuple.call = call i32 @_CMethodTuple.Main.9522ff908e97e267(), !dbg !150
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc49_45 = add i32 %Int.as.AddWith.impl.Op.call.loc49_31, %MethodTuple.call, !dbg !147
// CHECK:STDOUT:   %Discard.call = call i32 @_CDiscard.Main.9522ff908e97e267(), !dbg !151
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc49_62 = add i32 %Int.as.AddWith.impl.Op.call.loc49_45, %Discard.call, !dbg !147
// CHECK:STDOUT:   %Box.F.call = call i32 @_CF.Box.Main.9522ff908e97e267(), !dbg !152
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc49_75 = add i32 %Int.as.AddWith.impl.Op.call.loc49_62, %Box.F.call, !dbg !147
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call.loc49_75, !dbg !153
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CTuple.Main.9522ff908e97e267() #0 !dbg !154 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Take.call.ab4 = call i32 @_CTake.Main.1f03bbe8d00cdc13(ptr @tuple.6f2.9ed), !dbg !157
// CHECK:STDOUT:   ret i32 %Take.call.ab4, !dbg !158
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CStruct.Main.9522ff908e97e267() #0 !dbg !159 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Take.call.64b = call i32 @_CTake.Main.eab0bcee34c43f4b({ {} } zeroinitializer), !dbg !162
// CHECK:STDOUT:   ret i32 %Take.call.64b, !dbg !163
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CLetTuple.Main.9522ff908e97e267() #0 !dbg !164 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Take.call.02e = call i32 @_CTake.Main.1f03bbe8d00cdc13(ptr @tuple.0d9.loc31_38.5), !dbg !170
// CHECK:STDOUT:   ret i32 %Take.call.02e, !dbg !171
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CMethodTuple.Main.9522ff908e97e267() #0 !dbg !172 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Take.call.c60 = call i32 @_CTake.Main.1f03bbe8d00cdc13(ptr @tuple.799.515), !dbg !175
// CHECK:STDOUT:   ret i32 %Take.call.c60, !dbg !176
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CDiscard.Main.9522ff908e97e267() #0 !dbg !177 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 0, !dbg !180
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CF.Box.Main.9522ff908e97e267() #0 !dbg !181 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Take.call.247 = call i32 @_CTake.Main.1f03bbe8d00cdc13(ptr @tuple.6f2.9ed), !dbg !184
// CHECK:STDOUT:   ret i32 %Take.call.247, !dbg !185
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CTake.Main.1f03bbe8d00cdc13(ptr %f) #0 !dbg !186 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !191
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CTake.Main.eab0bcee34c43f4b({ {} } %f) #0 !dbg !193 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !198
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CTake.Main.1f03bbe8d00cdc13, { 3, 1, 0, 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!132}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!6, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !131 = !DIFile(filename: "requirement_through_template_instantiation.carbon", directory: "")
// CHECK:STDOUT: !132 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !131, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !133 = distinct !DISubprogram(name: "N", linkageName: "_CN.C.Main", scope: null, file: !131, line: 20, type: !11, spFlags: DISPFlagDefinition, unit: !132)
// CHECK:STDOUT: !136 = !DILocation(line: 20, column: 19, scope: !133)
// CHECK:STDOUT: !137 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.C.Main", scope: null, file: !131, line: 21, type: !9, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !143)
// CHECK:STDOUT: !138 = !DILocalVariable(arg: 1, scope: !137, type: !7)
// CHECK:STDOUT: !142 = !DILocation(line: 21, column: 32, scope: !137)
// CHECK:STDOUT: !143 = !{!138}
// CHECK:STDOUT: !144 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !131, line: 48, type: !11, spFlags: DISPFlagDefinition, unit: !132)
// CHECK:STDOUT: !147 = !DILocation(line: 49, column: 10, scope: !144)
// CHECK:STDOUT: !148 = !DILocation(line: 49, column: 21, scope: !144)
// CHECK:STDOUT: !149 = !DILocation(line: 49, column: 33, scope: !144)
// CHECK:STDOUT: !150 = !DILocation(line: 49, column: 47, scope: !144)
// CHECK:STDOUT: !151 = !DILocation(line: 49, column: 64, scope: !144)
// CHECK:STDOUT: !152 = !DILocation(line: 50, column: 10, scope: !144)
// CHECK:STDOUT: !153 = !DILocation(line: 49, column: 3, scope: !144)
// CHECK:STDOUT: !154 = distinct !DISubprogram(name: "Tuple", linkageName: "_CTuple.Main.9522ff908e97e267", scope: null, file: !131, line: 26, type: !11, spFlags: DISPFlagDefinition, unit: !132)
// CHECK:STDOUT: !157 = !DILocation(line: 26, column: 44, scope: !154)
// CHECK:STDOUT: !158 = !DILocation(line: 26, column: 37, scope: !154)
// CHECK:STDOUT: !159 = distinct !DISubprogram(name: "Struct", linkageName: "_CStruct.Main.9522ff908e97e267", scope: null, file: !131, line: 28, type: !11, spFlags: DISPFlagDefinition, unit: !132)
// CHECK:STDOUT: !162 = !DILocation(line: 28, column: 45, scope: !159)
// CHECK:STDOUT: !163 = !DILocation(line: 28, column: 38, scope: !159)
// CHECK:STDOUT: !164 = distinct !DISubprogram(name: "LetTuple", linkageName: "_CLetTuple.Main.9522ff908e97e267", scope: null, file: !131, line: 30, type: !11, spFlags: DISPFlagDefinition, unit: !132)
// CHECK:STDOUT: !170 = !DILocation(line: 32, column: 10, scope: !164)
// CHECK:STDOUT: !171 = !DILocation(line: 32, column: 3, scope: !164)
// CHECK:STDOUT: !172 = distinct !DISubprogram(name: "MethodTuple", linkageName: "_CMethodTuple.Main.9522ff908e97e267", scope: null, file: !131, line: 35, type: !11, spFlags: DISPFlagDefinition, unit: !132)
// CHECK:STDOUT: !175 = !DILocation(line: 35, column: 50, scope: !172)
// CHECK:STDOUT: !176 = !DILocation(line: 35, column: 43, scope: !172)
// CHECK:STDOUT: !177 = distinct !DISubprogram(name: "Discard", linkageName: "_CDiscard.Main.9522ff908e97e267", scope: null, file: !131, line: 37, type: !11, spFlags: DISPFlagDefinition, unit: !132)
// CHECK:STDOUT: !180 = !DILocation(line: 41, column: 3, scope: !177)
// CHECK:STDOUT: !181 = distinct !DISubprogram(name: "F", linkageName: "_CF.Box.Main.9522ff908e97e267", scope: null, file: !131, line: 45, type: !11, spFlags: DISPFlagDefinition, unit: !132)
// CHECK:STDOUT: !184 = !DILocation(line: 45, column: 26, scope: !181)
// CHECK:STDOUT: !185 = !DILocation(line: 45, column: 19, scope: !181)
// CHECK:STDOUT: !186 = distinct !DISubprogram(name: "Take", linkageName: "_CTake.Main.1f03bbe8d00cdc13", scope: null, file: !131, line: 24, type: !9, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !192)
// CHECK:STDOUT: !187 = !DILocalVariable(arg: 1, scope: !186, type: !7)
// CHECK:STDOUT: !191 = !DILocation(line: 24, column: 40, scope: !186)
// CHECK:STDOUT: !192 = !{!187}
// CHECK:STDOUT: !193 = distinct !DISubprogram(name: "Take", linkageName: "_CTake.Main.eab0bcee34c43f4b", scope: null, file: !131, line: 24, type: !9, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !199)
// CHECK:STDOUT: !194 = !DILocalVariable(arg: 1, scope: !193, type: !7)
// CHECK:STDOUT: !198 = !DILocation(line: 24, column: 40, scope: !193)
// CHECK:STDOUT: !199 = !{!194}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'requirement_typeof.carbon'
// CHECK:STDOUT: source_filename = "requirement_typeof.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @array.21e.loc41_3.1 = internal constant [0 x {}] zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CN.C.Main() #0 !dbg !218 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 2, !dbg !221
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CF.59ea7ce8a2779236:Z.Main"() #0 !dbg !222 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 9, !dbg !225
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CPointer.Main(ptr %p) #0 !dbg !226 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 3, !dbg !231
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CWrapped.Main(ptr %w) #0 !dbg !233 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !236
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUpstream.Main() #0 !dbg !238 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !240
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CSatisfied.Main() #0 !dbg !241 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !245
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !246 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CUpstream.Main(), !dbg !249
// CHECK:STDOUT:   %HasN.WithSelf.N.requirement.type.as.Z.impl.F.call = call i32 @"_CF.59ea7ce8a2779236:Z.Main"(), !dbg !250
// CHECK:STDOUT:   %Generic.call = call i32 @_CGeneric.Main.084a2801e0f5d754({} zeroinitializer), !dbg !251
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc51_33 = add i32 %HasN.WithSelf.N.requirement.type.as.Z.impl.F.call, %Generic.call, !dbg !250
// CHECK:STDOUT:   %Satisfied.call = call i32 @_CSatisfied.Main(), !dbg !252
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc51_46 = add i32 %Int.as.AddWith.impl.Op.call.loc51_33, %Satisfied.call, !dbg !250
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call.loc51_46, !dbg !253
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGeneric.Main.084a2801e0f5d754({} %x) #0 !dbg !254 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.var = alloca [0 x {}], align 1, !dbg !259
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %a.var), !dbg !259
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %a.var, ptr align 1 @array.21e.loc41_3.1, i64 0, i1 false), !dbg !259
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.1418cfe22cfd08a8(ptr %a.var), !dbg !259
// CHECK:STDOUT:   ret i32 4, !dbg !261
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.1418cfe22cfd08a8(ptr %t) #0 !dbg !263 {
// CHECK:STDOUT:   ret void, !dbg !268
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!215}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!6, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !27 = !{null, !7}
// CHECK:STDOUT: !28 = !DISubroutineType(types: !27)
// CHECK:STDOUT: !38 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !214 = !DIFile(filename: "requirement_typeof.carbon", directory: "")
// CHECK:STDOUT: !215 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !214, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !216 = !{null}
// CHECK:STDOUT: !217 = !DISubroutineType(types: !216)
// CHECK:STDOUT: !218 = distinct !DISubprogram(name: "N", linkageName: "_CN.C.Main", scope: null, file: !214, line: 25, type: !11, spFlags: DISPFlagDefinition, unit: !215)
// CHECK:STDOUT: !221 = !DILocation(line: 25, column: 19, scope: !218)
// CHECK:STDOUT: !222 = distinct !DISubprogram(name: "F", linkageName: "_CF.59ea7ce8a2779236:Z.Main", scope: null, file: !214, line: 33, type: !11, spFlags: DISPFlagDefinition, unit: !215)
// CHECK:STDOUT: !225 = !DILocation(line: 33, column: 19, scope: !222)
// CHECK:STDOUT: !226 = distinct !DISubprogram(name: "Pointer", linkageName: "_CPointer.Main", scope: null, file: !214, line: 36, type: !9, spFlags: DISPFlagDefinition, unit: !215, retainedNodes: !232)
// CHECK:STDOUT: !227 = !DILocalVariable(arg: 1, scope: !226, type: !7)
// CHECK:STDOUT: !231 = !DILocation(line: 36, column: 48, scope: !226)
// CHECK:STDOUT: !232 = !{!227}
// CHECK:STDOUT: !233 = distinct !DISubprogram(name: "Wrapped", linkageName: "_CWrapped.Main", scope: null, file: !214, line: 38, type: !28, spFlags: DISPFlagDefinition, unit: !215, retainedNodes: !237)
// CHECK:STDOUT: !234 = !DILocalVariable(arg: 1, scope: !233, type: !7)
// CHECK:STDOUT: !236 = !DILocation(line: 38, column: 1, scope: !233)
// CHECK:STDOUT: !237 = !{!234}
// CHECK:STDOUT: !238 = distinct !DISubprogram(name: "Upstream", linkageName: "_CUpstream.Main", scope: null, file: !214, line: 45, type: !217, spFlags: DISPFlagDefinition, unit: !215)
// CHECK:STDOUT: !240 = !DILocation(line: 45, column: 1, scope: !238)
// CHECK:STDOUT: !241 = distinct !DISubprogram(name: "Satisfied", linkageName: "_CSatisfied.Main", scope: null, file: !214, line: 47, type: !11, spFlags: DISPFlagDefinition, unit: !215)
// CHECK:STDOUT: !245 = !DILocation(line: 47, column: 53, scope: !241)
// CHECK:STDOUT: !246 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !214, line: 49, type: !11, spFlags: DISPFlagDefinition, unit: !215)
// CHECK:STDOUT: !249 = !DILocation(line: 50, column: 3, scope: !246)
// CHECK:STDOUT: !250 = !DILocation(line: 51, column: 10, scope: !246)
// CHECK:STDOUT: !251 = !DILocation(line: 51, column: 35, scope: !246)
// CHECK:STDOUT: !252 = !DILocation(line: 51, column: 48, scope: !246)
// CHECK:STDOUT: !253 = !DILocation(line: 51, column: 3, scope: !246)
// CHECK:STDOUT: !254 = distinct !DISubprogram(name: "Generic", linkageName: "_CGeneric.Main.084a2801e0f5d754", scope: null, file: !214, line: 40, type: !9, spFlags: DISPFlagDefinition, unit: !215, retainedNodes: !262)
// CHECK:STDOUT: !255 = !DILocalVariable(arg: 1, scope: !254, type: !7)
// CHECK:STDOUT: !259 = !DILocation(line: 41, column: 3, scope: !254)
// CHECK:STDOUT: !261 = !DILocation(line: 42, column: 3, scope: !254)
// CHECK:STDOUT: !262 = !{!255}
// CHECK:STDOUT: !263 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.1418cfe22cfd08a8", scope: null, file: !38, line: 36, type: !28, spFlags: DISPFlagDefinition, unit: !215, retainedNodes: !269)
// CHECK:STDOUT: !264 = !DILocalVariable(arg: 1, scope: !263, type: !7)
// CHECK:STDOUT: !268 = !DILocation(line: 36, column: 1, scope: !263)
// CHECK:STDOUT: !269 = !{!264}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'requirement_typeof_object.carbon'
// CHECK:STDOUT: source_filename = "requirement_typeof_object.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CM.59ea7ce8a2779236:Z.Main"(ptr %self) #0 !dbg !274 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 4, !dbg !279
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CN.C.Main() #0 !dbg !281 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 5, !dbg !284
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeW.Main(ptr sret({ {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }) %return) #0 !dbg !285 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc54_4.x = getelementptr inbounds nuw { {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }, ptr %return, i32 0, i32 4, !dbg !291
// CHECK:STDOUT:   store i32 3, ptr %.loc54_4.x, align 4, !dbg !291
// CHECK:STDOUT:   ret void, !dbg !292
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CRef.Main(ptr %f) #0 !dbg !293 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 2, !dbg !298
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !300 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %w.var = alloca { {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }, align 4, !dbg !303
// CHECK:STDOUT:   %.loc74_9.1.temp = alloca { {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }, align 4, !dbg !307
// CHECK:STDOUT:   %b.var = alloca { {}, i32 }, align 4, !dbg !308
// CHECK:STDOUT:   %.loc76_15.1.temp = alloca { {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }, align 4, !dbg !311
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %w.var), !dbg !303
// CHECK:STDOUT:   %.loc72_4.x = getelementptr inbounds nuw { {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }, ptr %w.var, i32 0, i32 4, !dbg !305
// CHECK:STDOUT:   store i32 3, ptr %.loc72_4.x, align 4, !dbg !305
// CHECK:STDOUT:   %.loc73.f = getelementptr inbounds nuw { {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }, ptr %w.var, i32 0, i32 0, !dbg !306
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc74_9.1.temp), !dbg !307
// CHECK:STDOUT:   call void @_CMakeW.Main(ptr %.loc74_9.1.temp), !dbg !307
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.057c6ba34801ecd4(ptr %.loc74_9.1.temp), !dbg !307
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !308
// CHECK:STDOUT:   %.loc76_4.k = getelementptr inbounds nuw { {}, i32 }, ptr %b.var, i32 0, i32 1, !dbg !310
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc76_15.1.temp), !dbg !311
// CHECK:STDOUT:   call void @_CMakeW.Main(ptr %.loc76_15.1.temp), !dbg !311
// CHECK:STDOUT:   %.loc76_16.1.x = getelementptr inbounds nuw { {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }, ptr %.loc76_15.1.temp, i32 0, i32 4, !dbg !311
// CHECK:STDOUT:   %.loc76_16.2 = load i32, ptr %.loc76_16.1.x, align 4, !dbg !311
// CHECK:STDOUT:   store i32 %.loc76_16.2, ptr %.loc76_4.k, align 4, !dbg !310
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.057c6ba34801ecd4(ptr %.loc76_15.1.temp), !dbg !311
// CHECK:STDOUT:   %.loc77.f = getelementptr inbounds nuw { {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }, ptr %w.var, i32 0, i32 0, !dbg !312
// CHECK:STDOUT:   call void @_CLetValue.Main.872926826cba281b(ptr %.loc77.f), !dbg !314
// CHECK:STDOUT:   %.loc78_11.1.x = getelementptr inbounds nuw { {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }, ptr %w.var, i32 0, i32 4, !dbg !315
// CHECK:STDOUT:   %.loc78_17.1.k = getelementptr inbounds nuw { {}, i32 }, ptr %b.var, i32 0, i32 1, !dbg !316
// CHECK:STDOUT:   %.loc78_11.2 = load i32, ptr %.loc78_11.1.x, align 4, !dbg !315
// CHECK:STDOUT:   %.loc78_17.2 = load i32, ptr %.loc78_17.1.k, align 4, !dbg !316
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc78_14 = add i32 %.loc78_11.2, %.loc78_17.2, !dbg !315
// CHECK:STDOUT:   %D.call = call i32 @_CD.Main.057c6ba34801ecd4(ptr %w.var), !dbg !319
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc78_20 = add i32 %Int.as.AddWith.impl.Op.call.loc78_14, %D.call, !dbg !315
// CHECK:STDOUT:   %.loc78_39.f = getelementptr inbounds nuw { {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }, ptr %w.var, i32 0, i32 0, !dbg !320
// CHECK:STDOUT:   %Ref.call = call i32 @_CRef.Main(ptr %.loc78_39.f), !dbg !322
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc78_28 = add i32 %Int.as.AddWith.impl.Op.call.loc78_20, %Ref.call, !dbg !315
// CHECK:STDOUT:   %.loc78_46.f = getelementptr inbounds nuw { {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }, ptr %w.var, i32 0, i32 0, !dbg !323
// CHECK:STDOUT:   %HasN.WithSelf.N.requirement.type.as.Z.impl.M.call.loc78_55 = call i32 @"_CM.59ea7ce8a2779236:Z.Main"(ptr %.loc78_46.f), !dbg !323
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc78_43 = add i32 %Int.as.AddWith.impl.Op.call.loc78_28, %HasN.WithSelf.N.requirement.type.as.Z.impl.M.call.loc78_55, !dbg !315
// CHECK:STDOUT:   %.loc78_60.t = getelementptr inbounds nuw { {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }, ptr %w.var, i32 0, i32 1, !dbg !324
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { {}, i32 }, ptr %.loc78_60.t, i32 0, i32 0, !dbg !324
// CHECK:STDOUT:   %HasN.WithSelf.N.requirement.type.as.Z.impl.M.call.loc78_71 = call i32 @"_CM.59ea7ce8a2779236:Z.Main"(ptr %tuple.elem0.tuple.elem), !dbg !324
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc78_57 = add i32 %Int.as.AddWith.impl.Op.call.loc78_43, %HasN.WithSelf.N.requirement.type.as.Z.impl.M.call.loc78_71, !dbg !315
// CHECK:STDOUT:   %.loc79_17.f = getelementptr inbounds nuw { {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }, ptr %w.var, i32 0, i32 0, !dbg !325
// CHECK:STDOUT:   %Pass.call = call i32 @_CPass.Main.872926826cba281b(ptr %.loc79_17.f), !dbg !327
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc78_73 = add i32 %Int.as.AddWith.impl.Op.call.loc78_57, %Pass.call, !dbg !315
// CHECK:STDOUT:   %.loc79_27.f = getelementptr inbounds nuw { {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }, ptr %w.var, i32 0, i32 0, !dbg !328
// CHECK:STDOUT:   %C.N.call = call i32 @_CN.C.Main(), !dbg !329
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc79 = add i32 %Int.as.AddWith.impl.Op.call.loc78_73, %C.N.call, !dbg !315
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.17565b4335e9b0ac(ptr %b.var), !dbg !308
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.057c6ba34801ecd4(ptr %w.var), !dbg !303
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call.loc79, !dbg !330
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.249921581a059ec9:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !331 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { {}, i32 }, ptr %self, i32 0, i32 1, !dbg !333
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem1.tuple.elem), !dbg !333
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { {}, i32 }, ptr %self, i32 0, i32 0, !dbg !333
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7ce42274c2b60cba(ptr %tuple.elem0.tuple.elem), !dbg !333
// CHECK:STDOUT:   ret void, !dbg !333
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.36d6fb0e2fe0e132:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !337 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc74_9.1.x = getelementptr inbounds nuw { {}, i32 }, ptr %self, i32 0, i32 1, !dbg !339
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc74_9.1.x), !dbg !339
// CHECK:STDOUT:   %.loc74_9.4.f = getelementptr inbounds nuw { {}, i32 }, ptr %self, i32 0, i32 0, !dbg !339
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.94b0df308e5d89ab(ptr %.loc74_9.4.f), !dbg !339
// CHECK:STDOUT:   ret void, !dbg !339
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.b90bb552ebbcc784:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !341 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc74_9.1.x = getelementptr inbounds nuw { {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }, ptr %self, i32 0, i32 4, !dbg !343
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc74_9.1.x), !dbg !343
// CHECK:STDOUT:   %.loc74_9.4.a = getelementptr inbounds nuw { {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }, ptr %self, i32 0, i32 3, !dbg !343
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8fde30b6af958687(ptr %.loc74_9.4.a), !dbg !343
// CHECK:STDOUT:   %.loc74_9.7.s = getelementptr inbounds nuw { {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }, ptr %self, i32 0, i32 2, !dbg !343
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e8b95f6845b6773d(ptr %.loc74_9.7.s), !dbg !343
// CHECK:STDOUT:   %.loc74_9.10.t = getelementptr inbounds nuw { {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }, ptr %self, i32 0, i32 1, !dbg !343
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.0ed72cbb61662724(ptr %.loc74_9.10.t), !dbg !343
// CHECK:STDOUT:   %.loc74_9.13.f = getelementptr inbounds nuw { {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }, ptr %self, i32 0, i32 0, !dbg !343
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7ce42274c2b60cba(ptr %.loc74_9.13.f), !dbg !343
// CHECK:STDOUT:   ret void, !dbg !343
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6d881cddc537b10e:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !345 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc74_9.1.x = getelementptr inbounds nuw { {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }, ptr %self, i32 0, i32 4, !dbg !347
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc74_9.1.x), !dbg !347
// CHECK:STDOUT:   %.loc74_9.4.a = getelementptr inbounds nuw { {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }, ptr %self, i32 0, i32 3, !dbg !347
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8fde30b6af958687(ptr %.loc74_9.4.a), !dbg !347
// CHECK:STDOUT:   %.loc74_9.7.s = getelementptr inbounds nuw { {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }, ptr %self, i32 0, i32 2, !dbg !347
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e8b95f6845b6773d(ptr %.loc74_9.7.s), !dbg !347
// CHECK:STDOUT:   %.loc74_9.10.t = getelementptr inbounds nuw { {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }, ptr %self, i32 0, i32 1, !dbg !347
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.0ed72cbb61662724(ptr %.loc74_9.10.t), !dbg !347
// CHECK:STDOUT:   %.loc74_9.13.f = getelementptr inbounds nuw { {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }, ptr %self, i32 0, i32 0, !dbg !347
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7ce42274c2b60cba(ptr %.loc74_9.13.f), !dbg !347
// CHECK:STDOUT:   ret void, !dbg !347
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.a3ed9d337a2fa54f:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !349 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc75_3.1.k = getelementptr inbounds nuw { {}, i32 }, ptr %self, i32 0, i32 1, !dbg !351
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc75_3.1.k), !dbg !351
// CHECK:STDOUT:   %.loc75_3.4.v = getelementptr inbounds nuw { {}, i32 }, ptr %self, i32 0, i32 0, !dbg !351
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7ce42274c2b60cba(ptr %.loc75_3.4.v), !dbg !351
// CHECK:STDOUT:   ret void, !dbg !351
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.e5f1784047b8c7bd:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !353 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc75_3.1.k = getelementptr inbounds nuw { {}, i32 }, ptr %self, i32 0, i32 1, !dbg !355
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc75_3.1.k), !dbg !355
// CHECK:STDOUT:   %.loc75_3.4.v = getelementptr inbounds nuw { {}, i32 }, ptr %self, i32 0, i32 0, !dbg !355
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7ce42274c2b60cba(ptr %.loc75_3.4.v), !dbg !355
// CHECK:STDOUT:   ret void, !dbg !355
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.057c6ba34801ecd4(ptr %t) #0 !dbg !357 {
// CHECK:STDOUT:   call void @"_COp.6d881cddc537b10e:core.SubobjectDestroy.Core"(ptr %t), !dbg !361
// CHECK:STDOUT:   ret void, !dbg !362
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CLetValue.Main.872926826cba281b(ptr %p) #0 !dbg !364 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !371
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CD.Main.057c6ba34801ecd4(ptr %p) #0 !dbg !373 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !378
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CPass.Main.872926826cba281b(ptr %p) #0 !dbg !380 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Take.call = call i32 @_CTake.Main.872926826cba281b(), !dbg !387
// CHECK:STDOUT:   ret i32 %Take.call, !dbg !388
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.17565b4335e9b0ac(ptr %t) #0 !dbg !390 {
// CHECK:STDOUT:   call void @"_COp.e5f1784047b8c7bd:core.SubobjectDestroy.Core"(ptr %t), !dbg !394
// CHECK:STDOUT:   ret void, !dbg !395
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !397 {
// CHECK:STDOUT:   ret void, !dbg !402
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7ce42274c2b60cba(ptr %t) #0 !dbg !404 {
// CHECK:STDOUT:   ret void, !dbg !409
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.94b0df308e5d89ab(ptr %t) #0 !dbg !411 {
// CHECK:STDOUT:   ret void, !dbg !416
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.8fde30b6af958687(ptr %t) #0 !dbg !418 {
// CHECK:STDOUT:   ret void, !dbg !423
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.e8b95f6845b6773d(ptr %t) #0 !dbg !425 {
// CHECK:STDOUT:   call void @"_COp.36d6fb0e2fe0e132:core.SubobjectDestroy.Core"(ptr %t), !dbg !429
// CHECK:STDOUT:   ret void, !dbg !430
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.0ed72cbb61662724(ptr %t) #0 !dbg !432 {
// CHECK:STDOUT:   call void @"_COp.249921581a059ec9:core.SubobjectDestroy.Core"(ptr %t), !dbg !436
// CHECK:STDOUT:   ret void, !dbg !437
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CTake.Main.872926826cba281b() #0 !dbg !439 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !443
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.057c6ba34801ecd4, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.7ce42274c2b60cba, { 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.8fde30b6af958687, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.e8b95f6845b6773d, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.0ed72cbb61662724, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!271}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!6, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !27 = !{null, !7}
// CHECK:STDOUT: !28 = !DISubroutineType(types: !27)
// CHECK:STDOUT: !38 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !270 = !DIFile(filename: "requirement_typeof_object.carbon", directory: "")
// CHECK:STDOUT: !271 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !270, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !272 = !{!7}
// CHECK:STDOUT: !273 = !DISubroutineType(types: !272)
// CHECK:STDOUT: !274 = distinct !DISubprogram(name: "M", linkageName: "_CM.59ea7ce8a2779236:Z.Main", scope: null, file: !270, line: 28, type: !9, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !280)
// CHECK:STDOUT: !275 = !DILocalVariable(arg: 1, scope: !274, type: !7)
// CHECK:STDOUT: !279 = !DILocation(line: 28, column: 34, scope: !274)
// CHECK:STDOUT: !280 = !{!275}
// CHECK:STDOUT: !281 = distinct !DISubprogram(name: "N", linkageName: "_CN.C.Main", scope: null, file: !270, line: 32, type: !11, spFlags: DISPFlagDefinition, unit: !271)
// CHECK:STDOUT: !284 = !DILocation(line: 32, column: 19, scope: !281)
// CHECK:STDOUT: !285 = distinct !DISubprogram(name: "MakeW", linkageName: "_CMakeW.Main", scope: null, file: !270, line: 52, type: !273, spFlags: DISPFlagDefinition, unit: !271)
// CHECK:STDOUT: !291 = !DILocation(line: 54, column: 3, scope: !285)
// CHECK:STDOUT: !292 = !DILocation(line: 55, column: 3, scope: !285)
// CHECK:STDOUT: !293 = distinct !DISubprogram(name: "Ref", linkageName: "_CRef.Main", scope: null, file: !270, line: 60, type: !9, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !299)
// CHECK:STDOUT: !294 = !DILocalVariable(arg: 1, scope: !293, type: !7)
// CHECK:STDOUT: !298 = !DILocation(line: 60, column: 47, scope: !293)
// CHECK:STDOUT: !299 = !{!294}
// CHECK:STDOUT: !300 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !270, line: 70, type: !11, spFlags: DISPFlagDefinition, unit: !271)
// CHECK:STDOUT: !303 = !DILocation(line: 71, column: 3, scope: !300)
// CHECK:STDOUT: !305 = !DILocation(line: 72, column: 3, scope: !300)
// CHECK:STDOUT: !306 = !DILocation(line: 73, column: 3, scope: !300)
// CHECK:STDOUT: !307 = !DILocation(line: 74, column: 3, scope: !300)
// CHECK:STDOUT: !308 = !DILocation(line: 75, column: 3, scope: !300)
// CHECK:STDOUT: !310 = !DILocation(line: 76, column: 3, scope: !300)
// CHECK:STDOUT: !311 = !DILocation(line: 76, column: 9, scope: !300)
// CHECK:STDOUT: !312 = !DILocation(line: 77, column: 13, scope: !300)
// CHECK:STDOUT: !314 = !DILocation(line: 77, column: 3, scope: !300)
// CHECK:STDOUT: !315 = !DILocation(line: 78, column: 10, scope: !300)
// CHECK:STDOUT: !316 = !DILocation(line: 78, column: 16, scope: !300)
// CHECK:STDOUT: !319 = !DILocation(line: 78, column: 22, scope: !300)
// CHECK:STDOUT: !320 = !DILocation(line: 78, column: 38, scope: !300)
// CHECK:STDOUT: !322 = !DILocation(line: 78, column: 30, scope: !300)
// CHECK:STDOUT: !323 = !DILocation(line: 78, column: 45, scope: !300)
// CHECK:STDOUT: !324 = !DILocation(line: 78, column: 59, scope: !300)
// CHECK:STDOUT: !325 = !DILocation(line: 79, column: 16, scope: !300)
// CHECK:STDOUT: !327 = !DILocation(line: 79, column: 10, scope: !300)
// CHECK:STDOUT: !328 = !DILocation(line: 79, column: 26, scope: !300)
// CHECK:STDOUT: !329 = !DILocation(line: 79, column: 23, scope: !300)
// CHECK:STDOUT: !330 = !DILocation(line: 78, column: 3, scope: !300)
// CHECK:STDOUT: !331 = distinct !DISubprogram(name: "Op", linkageName: "_COp.249921581a059ec9:core.SubobjectDestroy.Core", scope: null, file: !270, line: 74, type: !28, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !336)
// CHECK:STDOUT: !332 = !DILocalVariable(arg: 1, scope: !331, type: !7)
// CHECK:STDOUT: !333 = !DILocation(line: 74, column: 3, scope: !331)
// CHECK:STDOUT: !334 = !{null, !6}
// CHECK:STDOUT: !335 = !DISubroutineType(types: !334)
// CHECK:STDOUT: !336 = !{!332}
// CHECK:STDOUT: !337 = distinct !DISubprogram(name: "Op", linkageName: "_COp.36d6fb0e2fe0e132:core.SubobjectDestroy.Core", scope: null, file: !270, line: 74, type: !28, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !340)
// CHECK:STDOUT: !338 = !DILocalVariable(arg: 1, scope: !337, type: !7)
// CHECK:STDOUT: !339 = !DILocation(line: 74, column: 3, scope: !337)
// CHECK:STDOUT: !340 = !{!338}
// CHECK:STDOUT: !341 = distinct !DISubprogram(name: "Op", linkageName: "_COp.b90bb552ebbcc784:core.SubobjectDestroy.Core", scope: null, file: !270, line: 74, type: !28, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !344)
// CHECK:STDOUT: !342 = !DILocalVariable(arg: 1, scope: !341, type: !7)
// CHECK:STDOUT: !343 = !DILocation(line: 74, column: 3, scope: !341)
// CHECK:STDOUT: !344 = !{!342}
// CHECK:STDOUT: !345 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6d881cddc537b10e:core.SubobjectDestroy.Core", scope: null, file: !270, line: 74, type: !28, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !348)
// CHECK:STDOUT: !346 = !DILocalVariable(arg: 1, scope: !345, type: !7)
// CHECK:STDOUT: !347 = !DILocation(line: 74, column: 3, scope: !345)
// CHECK:STDOUT: !348 = !{!346}
// CHECK:STDOUT: !349 = distinct !DISubprogram(name: "Op", linkageName: "_COp.a3ed9d337a2fa54f:core.SubobjectDestroy.Core", scope: null, file: !270, line: 75, type: !28, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !352)
// CHECK:STDOUT: !350 = !DILocalVariable(arg: 1, scope: !349, type: !7)
// CHECK:STDOUT: !351 = !DILocation(line: 75, column: 3, scope: !349)
// CHECK:STDOUT: !352 = !{!350}
// CHECK:STDOUT: !353 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e5f1784047b8c7bd:core.SubobjectDestroy.Core", scope: null, file: !270, line: 75, type: !28, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !356)
// CHECK:STDOUT: !354 = !DILocalVariable(arg: 1, scope: !353, type: !7)
// CHECK:STDOUT: !355 = !DILocation(line: 75, column: 3, scope: !353)
// CHECK:STDOUT: !356 = !{!354}
// CHECK:STDOUT: !357 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.057c6ba34801ecd4", scope: null, file: !38, line: 36, type: !28, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !363)
// CHECK:STDOUT: !358 = !DILocalVariable(arg: 1, scope: !357, type: !7)
// CHECK:STDOUT: !361 = !DILocation(line: 38, column: 5, scope: !357)
// CHECK:STDOUT: !362 = !DILocation(line: 36, column: 1, scope: !357)
// CHECK:STDOUT: !363 = !{!358}
// CHECK:STDOUT: !364 = distinct !DISubprogram(name: "LetValue", linkageName: "_CLetValue.Main.872926826cba281b", scope: null, file: !270, line: 66, type: !28, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !372)
// CHECK:STDOUT: !365 = !DILocalVariable(arg: 1, scope: !364, type: !7)
// CHECK:STDOUT: !371 = !DILocation(line: 66, column: 1, scope: !364)
// CHECK:STDOUT: !372 = !{!365}
// CHECK:STDOUT: !373 = distinct !DISubprogram(name: "D", linkageName: "_CD.Main.057c6ba34801ecd4", scope: null, file: !270, line: 58, type: !9, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !379)
// CHECK:STDOUT: !374 = !DILocalVariable(arg: 1, scope: !373, type: !7)
// CHECK:STDOUT: !378 = !DILocation(line: 58, column: 46, scope: !373)
// CHECK:STDOUT: !379 = !{!374}
// CHECK:STDOUT: !380 = distinct !DISubprogram(name: "Pass", linkageName: "_CPass.Main.872926826cba281b", scope: null, file: !270, line: 64, type: !9, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !389)
// CHECK:STDOUT: !381 = !DILocalVariable(arg: 1, scope: !380, type: !7)
// CHECK:STDOUT: !387 = !DILocation(line: 64, column: 41, scope: !380)
// CHECK:STDOUT: !388 = !DILocation(line: 64, column: 34, scope: !380)
// CHECK:STDOUT: !389 = !{!381}
// CHECK:STDOUT: !390 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.17565b4335e9b0ac", scope: null, file: !38, line: 36, type: !28, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !396)
// CHECK:STDOUT: !391 = !DILocalVariable(arg: 1, scope: !390, type: !7)
// CHECK:STDOUT: !394 = !DILocation(line: 38, column: 5, scope: !390)
// CHECK:STDOUT: !395 = !DILocation(line: 36, column: 1, scope: !390)
// CHECK:STDOUT: !396 = !{!391}
// CHECK:STDOUT: !397 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !38, line: 36, type: !335, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !403)
// CHECK:STDOUT: !398 = !DILocalVariable(arg: 1, scope: !397, type: !6)
// CHECK:STDOUT: !402 = !DILocation(line: 36, column: 1, scope: !397)
// CHECK:STDOUT: !403 = !{!398}
// CHECK:STDOUT: !404 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7ce42274c2b60cba", scope: null, file: !38, line: 36, type: !28, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !410)
// CHECK:STDOUT: !405 = !DILocalVariable(arg: 1, scope: !404, type: !7)
// CHECK:STDOUT: !409 = !DILocation(line: 36, column: 1, scope: !404)
// CHECK:STDOUT: !410 = !{!405}
// CHECK:STDOUT: !411 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.94b0df308e5d89ab", scope: null, file: !38, line: 36, type: !28, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !417)
// CHECK:STDOUT: !412 = !DILocalVariable(arg: 1, scope: !411, type: !7)
// CHECK:STDOUT: !416 = !DILocation(line: 36, column: 1, scope: !411)
// CHECK:STDOUT: !417 = !{!412}
// CHECK:STDOUT: !418 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.8fde30b6af958687", scope: null, file: !38, line: 36, type: !28, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !424)
// CHECK:STDOUT: !419 = !DILocalVariable(arg: 1, scope: !418, type: !7)
// CHECK:STDOUT: !423 = !DILocation(line: 36, column: 1, scope: !418)
// CHECK:STDOUT: !424 = !{!419}
// CHECK:STDOUT: !425 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.e8b95f6845b6773d", scope: null, file: !38, line: 36, type: !28, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !431)
// CHECK:STDOUT: !426 = !DILocalVariable(arg: 1, scope: !425, type: !7)
// CHECK:STDOUT: !429 = !DILocation(line: 38, column: 5, scope: !425)
// CHECK:STDOUT: !430 = !DILocation(line: 36, column: 1, scope: !425)
// CHECK:STDOUT: !431 = !{!426}
// CHECK:STDOUT: !432 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.0ed72cbb61662724", scope: null, file: !38, line: 36, type: !28, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !438)
// CHECK:STDOUT: !433 = !DILocalVariable(arg: 1, scope: !432, type: !7)
// CHECK:STDOUT: !436 = !DILocation(line: 38, column: 5, scope: !432)
// CHECK:STDOUT: !437 = !DILocation(line: 36, column: 1, scope: !432)
// CHECK:STDOUT: !438 = !{!433}
// CHECK:STDOUT: !439 = distinct !DISubprogram(name: "Take", linkageName: "_CTake.Main.872926826cba281b", scope: null, file: !270, line: 62, type: !11, spFlags: DISPFlagDefinition, unit: !271)
// CHECK:STDOUT: !443 = !DILocation(line: 62, column: 40, scope: !439)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'require_self_argument.carbon'
// CHECK:STDOUT: source_filename = "require_self_argument.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val = internal constant { i32 } { i32 1 }
// CHECK:STDOUT: @C.val.loc41_21.9 = internal constant { i32 } { i32 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CGet.C.Main(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !448 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc28_40.1.v = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !453
// CHECK:STDOUT:   %.loc28_40.2 = load i32, ptr %.loc28_40.1.v, align 4, !dbg !453
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc28_40.2, 1, !dbg !453
// CHECK:STDOUT:   %.loc28_46.2.v = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !454
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %.loc28_46.2.v, align 4, !dbg !454
// CHECK:STDOUT:   ret void, !dbg !455
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CV.C.Main(ptr %self) #0 !dbg !457 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc29_34.1.v = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !462
// CHECK:STDOUT:   %.loc29_34.2 = load i32, ptr %.loc29_34.1.v, align 4, !dbg !462
// CHECK:STDOUT:   ret i32 %.loc29_34.2, !dbg !463
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CDo.C.Main:Conv.9522ff908e97e267.Main"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !465 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc33_39.1.v = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !470
// CHECK:STDOUT:   %.loc33_39.2 = load i32, ptr %.loc33_39.1.v, align 4, !dbg !470
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc33_39.2, 2, !dbg !470
// CHECK:STDOUT:   %.loc33_45.2.v = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !471
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %.loc33_45.2.v, align 4, !dbg !471
// CHECK:STDOUT:   ret void, !dbg !472
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !474 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc41_21.3.temp = alloca { i32 }, align 4, !dbg !477
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc41_21.3.temp), !dbg !477
// CHECK:STDOUT:   %.loc41_21.4.v = getelementptr inbounds nuw { i32 }, ptr %.loc41_21.3.temp, i32 0, i32 0, !dbg !477
// CHECK:STDOUT:   %CallDo.call = call i32 @_CCallDo.Main.cf1415c23295c595(ptr @C.val.loc41_21.9), !dbg !481
// CHECK:STDOUT:   %CallGet.call = call i32 @_CCallGet.Main.2eb69dd0c58be63c(ptr @C.val.loc41_21.9), !dbg !483
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %CallDo.call, %CallGet.call, !dbg !481
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.356af3b6aef18564(ptr @C.val), !dbg !477
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !484
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.8ce97e948e8f3b32:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !485 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc41_21.1.v = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !487
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc41_21.1.v), !dbg !487
// CHECK:STDOUT:   ret void, !dbg !487
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.08d9e38b928ba575:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !489 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc41_21.1.v = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !491
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc41_21.1.v), !dbg !491
// CHECK:STDOUT:   ret void, !dbg !491
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CCallDo.Main.cf1415c23295c595(ptr %x) #0 !dbg !493 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.29d69a.2.temp = alloca { i32 }, align 4, !dbg !498
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.29d69a.2.temp), !dbg !498
// CHECK:STDOUT:   call void @"_CDo.C.Main:Conv.9522ff908e97e267.Main"(ptr %.29d69a.2.temp, ptr %x), !dbg !498
// CHECK:STDOUT:   %C.V.call.882 = call i32 @_CV.C.Main(ptr %.29d69a.2.temp), !dbg !498
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.356af3b6aef18564(ptr %.29d69a.2.temp), !dbg !498
// CHECK:STDOUT:   ret i32 %C.V.call.882, !dbg !499
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CCallGet.Main.2eb69dd0c58be63c(ptr %x) #0 !dbg !501 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.29d69a.1.temp = alloca { i32 }, align 4, !dbg !506
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.29d69a.1.temp), !dbg !506
// CHECK:STDOUT:   call void @_CGet.C.Main(ptr %.29d69a.1.temp, ptr %x), !dbg !506
// CHECK:STDOUT:   %C.V.call.ce0 = call i32 @_CV.C.Main(ptr %.29d69a.1.temp), !dbg !506
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.356af3b6aef18564(ptr %.29d69a.1.temp), !dbg !506
// CHECK:STDOUT:   ret i32 %C.V.call.ce0, !dbg !507
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.356af3b6aef18564(ptr %t) #0 !dbg !509 {
// CHECK:STDOUT:   call void @"_COp.08d9e38b928ba575:core.SubobjectDestroy.Core"(ptr %t), !dbg !513
// CHECK:STDOUT:   ret void, !dbg !514
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !516 {
// CHECK:STDOUT:   ret void, !dbg !521
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.356af3b6aef18564, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!445}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!6, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !27 = !{null, !7}
// CHECK:STDOUT: !28 = !DISubroutineType(types: !27)
// CHECK:STDOUT: !38 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !334 = !{null, !6}
// CHECK:STDOUT: !335 = !DISubroutineType(types: !334)
// CHECK:STDOUT: !444 = !DIFile(filename: "require_self_argument.carbon", directory: "")
// CHECK:STDOUT: !445 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !444, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !446 = !{!7, !7}
// CHECK:STDOUT: !447 = !DISubroutineType(types: !446)
// CHECK:STDOUT: !448 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.C.Main", scope: null, file: !444, line: 28, type: !447, spFlags: DISPFlagDefinition, unit: !445, retainedNodes: !456)
// CHECK:STDOUT: !449 = !DILocalVariable(arg: 1, scope: !448, type: !7)
// CHECK:STDOUT: !453 = !DILocation(line: 28, column: 36, scope: !448)
// CHECK:STDOUT: !454 = !DILocation(line: 28, column: 30, scope: !448)
// CHECK:STDOUT: !455 = !DILocation(line: 28, column: 23, scope: !448)
// CHECK:STDOUT: !456 = !{!449}
// CHECK:STDOUT: !457 = distinct !DISubprogram(name: "V", linkageName: "_CV.C.Main", scope: null, file: !444, line: 29, type: !9, spFlags: DISPFlagDefinition, unit: !445, retainedNodes: !464)
// CHECK:STDOUT: !458 = !DILocalVariable(arg: 1, scope: !457, type: !7)
// CHECK:STDOUT: !462 = !DILocation(line: 29, column: 30, scope: !457)
// CHECK:STDOUT: !463 = !DILocation(line: 29, column: 23, scope: !457)
// CHECK:STDOUT: !464 = !{!458}
// CHECK:STDOUT: !465 = distinct !DISubprogram(name: "Do", linkageName: "_CDo.C.Main:Conv.9522ff908e97e267.Main", scope: null, file: !444, line: 33, type: !447, spFlags: DISPFlagDefinition, unit: !445, retainedNodes: !473)
// CHECK:STDOUT: !466 = !DILocalVariable(arg: 1, scope: !465, type: !7)
// CHECK:STDOUT: !470 = !DILocation(line: 33, column: 35, scope: !465)
// CHECK:STDOUT: !471 = !DILocation(line: 33, column: 29, scope: !465)
// CHECK:STDOUT: !472 = !DILocation(line: 33, column: 22, scope: !465)
// CHECK:STDOUT: !473 = !{!466}
// CHECK:STDOUT: !474 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !444, line: 40, type: !11, spFlags: DISPFlagDefinition, unit: !445)
// CHECK:STDOUT: !477 = !DILocation(line: 41, column: 14, scope: !474)
// CHECK:STDOUT: !481 = !DILocation(line: 42, column: 10, scope: !474)
// CHECK:STDOUT: !483 = !DILocation(line: 42, column: 22, scope: !474)
// CHECK:STDOUT: !484 = !DILocation(line: 42, column: 3, scope: !474)
// CHECK:STDOUT: !485 = distinct !DISubprogram(name: "Op", linkageName: "_COp.8ce97e948e8f3b32:core.SubobjectDestroy.Core", scope: null, file: !444, line: 41, type: !28, spFlags: DISPFlagDefinition, unit: !445, retainedNodes: !488)
// CHECK:STDOUT: !486 = !DILocalVariable(arg: 1, scope: !485, type: !7)
// CHECK:STDOUT: !487 = !DILocation(line: 41, column: 14, scope: !485)
// CHECK:STDOUT: !488 = !{!486}
// CHECK:STDOUT: !489 = distinct !DISubprogram(name: "Op", linkageName: "_COp.08d9e38b928ba575:core.SubobjectDestroy.Core", scope: null, file: !444, line: 41, type: !28, spFlags: DISPFlagDefinition, unit: !445, retainedNodes: !492)
// CHECK:STDOUT: !490 = !DILocalVariable(arg: 1, scope: !489, type: !7)
// CHECK:STDOUT: !491 = !DILocation(line: 41, column: 14, scope: !489)
// CHECK:STDOUT: !492 = !{!490}
// CHECK:STDOUT: !493 = distinct !DISubprogram(name: "CallDo", linkageName: "_CCallDo.Main.cf1415c23295c595", scope: null, file: !444, line: 36, type: !9, spFlags: DISPFlagDefinition, unit: !445, retainedNodes: !500)
// CHECK:STDOUT: !494 = !DILocalVariable(arg: 1, scope: !493, type: !7)
// CHECK:STDOUT: !498 = !DILocation(line: 36, column: 55, scope: !493)
// CHECK:STDOUT: !499 = !DILocation(line: 36, column: 48, scope: !493)
// CHECK:STDOUT: !500 = !{!494}
// CHECK:STDOUT: !501 = distinct !DISubprogram(name: "CallGet", linkageName: "_CCallGet.Main.2eb69dd0c58be63c", scope: null, file: !444, line: 38, type: !9, spFlags: DISPFlagDefinition, unit: !445, retainedNodes: !508)
// CHECK:STDOUT: !502 = !DILocalVariable(arg: 1, scope: !501, type: !7)
// CHECK:STDOUT: !506 = !DILocation(line: 38, column: 55, scope: !501)
// CHECK:STDOUT: !507 = !DILocation(line: 38, column: 48, scope: !501)
// CHECK:STDOUT: !508 = !{!502}
// CHECK:STDOUT: !509 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.356af3b6aef18564", scope: null, file: !38, line: 36, type: !28, spFlags: DISPFlagDefinition, unit: !445, retainedNodes: !515)
// CHECK:STDOUT: !510 = !DILocalVariable(arg: 1, scope: !509, type: !7)
// CHECK:STDOUT: !513 = !DILocation(line: 38, column: 5, scope: !509)
// CHECK:STDOUT: !514 = !DILocation(line: 36, column: 1, scope: !509)
// CHECK:STDOUT: !515 = !{!510}
// CHECK:STDOUT: !516 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !38, line: 36, type: !335, spFlags: DISPFlagDefinition, unit: !445, retainedNodes: !522)
// CHECK:STDOUT: !517 = !DILocalVariable(arg: 1, scope: !516, type: !6)
// CHECK:STDOUT: !521 = !DILocation(line: 36, column: 1, scope: !516)
// CHECK:STDOUT: !522 = !{!517}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'overload_probe_require.carbon'
// CHECK:STDOUT: source_filename = "overload_probe_require.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val = internal constant { i32 } { i32 3 }
// CHECK:STDOUT: @D.val = internal constant { i32 } { i32 3 }
// CHECK:STDOUT: @C.val.loc44_21.9 = internal constant { i32 } { i32 3 }
// CHECK:STDOUT: @D.val.loc45_21.9 = internal constant { i32 } { i32 3 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CK.C.Main:J.Main"(ptr %self) #0 !dbg !525 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc28_36.1.v = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !530
// CHECK:STDOUT:   %.loc28_36.2 = load i32, ptr %.loc28_36.1.v, align 4, !dbg !530
// CHECK:STDOUT:   ret i32 %.loc28_36.2, !dbg !531
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CWrap.C.Main(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !533 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc30_46.1.v = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !538
// CHECK:STDOUT:   %.loc30_46.2 = load i32, ptr %.loc30_46.1.v, align 4, !dbg !538
// CHECK:STDOUT:   %.loc30_48.2.k = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !539
// CHECK:STDOUT:   store i32 %.loc30_46.2, ptr %.loc30_48.2.k, align 4, !dbg !539
// CHECK:STDOUT:   ret void, !dbg !540
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CV.C.Main(ptr %self) #0 !dbg !542 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc31_34.1.v = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !547
// CHECK:STDOUT:   %.loc31_34.2 = load i32, ptr %.loc31_34.1.v, align 4, !dbg !547
// CHECK:STDOUT:   ret i32 %.loc31_34.2, !dbg !548
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CWrap.D.Main(ptr %self) #0 !dbg !550 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc36_37.1.v = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !555
// CHECK:STDOUT:   %.loc36_37.2 = load i32, ptr %.loc36_37.1.v, align 4, !dbg !555
// CHECK:STDOUT:   ret i32 %.loc36_37.2, !dbg !556
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CV.D.Main(ptr %self) #0 !dbg !558 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc37_34.1.v = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !563
// CHECK:STDOUT:   %.loc37_34.2 = load i32, ptr %.loc37_34.1.v, align 4, !dbg !563
// CHECK:STDOUT:   ret i32 %.loc37_34.2, !dbg !564
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !566 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc44_21.3.temp = alloca { i32 }, align 4, !dbg !569
// CHECK:STDOUT:   %.loc45_21.3.temp = alloca { i32 }, align 4, !dbg !572
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc44_21.3.temp), !dbg !569
// CHECK:STDOUT:   %.loc44_21.4.v = getelementptr inbounds nuw { i32 }, ptr %.loc44_21.3.temp, i32 0, i32 0, !dbg !569
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc45_21.3.temp), !dbg !572
// CHECK:STDOUT:   %.loc45_21.4.v = getelementptr inbounds nuw { i32 }, ptr %.loc45_21.3.temp, i32 0, i32 0, !dbg !572
// CHECK:STDOUT:   %P.call.loc46_13 = call i32 @"_CP:overload0.Main.867fc9b303a9d4e5"(ptr @C.val.loc44_21.9), !dbg !576
// CHECK:STDOUT:   %Int.as.MulWith.impl.Op.call = mul i32 %P.call.loc46_13, 2, !dbg !576
// CHECK:STDOUT:   %P.call.loc46_24 = call i32 @"_CP:overload1.Main.931317eeae6ffe17"(ptr @D.val.loc45_21.9), !dbg !578
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %Int.as.MulWith.impl.Op.call, %P.call.loc46_24, !dbg !576
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.call = sub i32 %Int.as.AddWith.impl.Op.call, 40, !dbg !576
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.0ee92c77788c7639(ptr @D.val), !dbg !572
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.356af3b6aef18564(ptr @C.val), !dbg !569
// CHECK:STDOUT:   ret i32 %Int.as.SubWith.impl.Op.call, !dbg !579
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.8ce97e948e8f3b32:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !580 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc45_21.1.v = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !582
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc45_21.1.v), !dbg !582
// CHECK:STDOUT:   ret void, !dbg !582
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.a50fd899f969e609:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !584 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc45_21.1.v = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !586
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc45_21.1.v), !dbg !586
// CHECK:STDOUT:   ret void, !dbg !586
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.08d9e38b928ba575:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !588 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc44_21.1.v = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !590
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc44_21.1.v), !dbg !590
// CHECK:STDOUT:   ret void, !dbg !590
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CP:overload0.Main.867fc9b303a9d4e5"(ptr %x) #0 !dbg !592 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 10, !dbg !597
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CP:overload1.Main.931317eeae6ffe17"(ptr %x) #0 !dbg !599 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 20, !dbg !604
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.0ee92c77788c7639(ptr %t) #0 !dbg !606 {
// CHECK:STDOUT:   call void @"_COp.a50fd899f969e609:core.SubobjectDestroy.Core"(ptr %t), !dbg !610
// CHECK:STDOUT:   ret void, !dbg !611
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.356af3b6aef18564(ptr %t) #0 !dbg !613 {
// CHECK:STDOUT:   call void @"_COp.08d9e38b928ba575:core.SubobjectDestroy.Core"(ptr %t), !dbg !617
// CHECK:STDOUT:   ret void, !dbg !618
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !620 {
// CHECK:STDOUT:   ret void, !dbg !625
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!524}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!6, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !27 = !{null, !7}
// CHECK:STDOUT: !28 = !DISubroutineType(types: !27)
// CHECK:STDOUT: !38 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !334 = !{null, !6}
// CHECK:STDOUT: !335 = !DISubroutineType(types: !334)
// CHECK:STDOUT: !446 = !{!7, !7}
// CHECK:STDOUT: !447 = !DISubroutineType(types: !446)
// CHECK:STDOUT: !523 = !DIFile(filename: "overload_probe_require.carbon", directory: "")
// CHECK:STDOUT: !524 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !523, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !525 = distinct !DISubprogram(name: "K", linkageName: "_CK.C.Main:J.Main", scope: null, file: !523, line: 28, type: !9, spFlags: DISPFlagDefinition, unit: !524, retainedNodes: !532)
// CHECK:STDOUT: !526 = !DILocalVariable(arg: 1, scope: !525, type: !7)
// CHECK:STDOUT: !530 = !DILocation(line: 28, column: 32, scope: !525)
// CHECK:STDOUT: !531 = !DILocation(line: 28, column: 25, scope: !525)
// CHECK:STDOUT: !532 = !{!526}
// CHECK:STDOUT: !533 = distinct !DISubprogram(name: "Wrap", linkageName: "_CWrap.C.Main", scope: null, file: !523, line: 30, type: !447, spFlags: DISPFlagDefinition, unit: !524, retainedNodes: !541)
// CHECK:STDOUT: !534 = !DILocalVariable(arg: 1, scope: !533, type: !7)
// CHECK:STDOUT: !538 = !DILocation(line: 30, column: 42, scope: !533)
// CHECK:STDOUT: !539 = !DILocation(line: 30, column: 36, scope: !533)
// CHECK:STDOUT: !540 = !DILocation(line: 30, column: 29, scope: !533)
// CHECK:STDOUT: !541 = !{!534}
// CHECK:STDOUT: !542 = distinct !DISubprogram(name: "V", linkageName: "_CV.C.Main", scope: null, file: !523, line: 31, type: !9, spFlags: DISPFlagDefinition, unit: !524, retainedNodes: !549)
// CHECK:STDOUT: !543 = !DILocalVariable(arg: 1, scope: !542, type: !7)
// CHECK:STDOUT: !547 = !DILocation(line: 31, column: 30, scope: !542)
// CHECK:STDOUT: !548 = !DILocation(line: 31, column: 23, scope: !542)
// CHECK:STDOUT: !549 = !{!543}
// CHECK:STDOUT: !550 = distinct !DISubprogram(name: "Wrap", linkageName: "_CWrap.D.Main", scope: null, file: !523, line: 36, type: !9, spFlags: DISPFlagDefinition, unit: !524, retainedNodes: !557)
// CHECK:STDOUT: !551 = !DILocalVariable(arg: 1, scope: !550, type: !7)
// CHECK:STDOUT: !555 = !DILocation(line: 36, column: 33, scope: !550)
// CHECK:STDOUT: !556 = !DILocation(line: 36, column: 26, scope: !550)
// CHECK:STDOUT: !557 = !{!551}
// CHECK:STDOUT: !558 = distinct !DISubprogram(name: "V", linkageName: "_CV.D.Main", scope: null, file: !523, line: 37, type: !9, spFlags: DISPFlagDefinition, unit: !524, retainedNodes: !565)
// CHECK:STDOUT: !559 = !DILocalVariable(arg: 1, scope: !558, type: !7)
// CHECK:STDOUT: !563 = !DILocation(line: 37, column: 30, scope: !558)
// CHECK:STDOUT: !564 = !DILocation(line: 37, column: 23, scope: !558)
// CHECK:STDOUT: !565 = !{!559}
// CHECK:STDOUT: !566 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !523, line: 43, type: !11, spFlags: DISPFlagDefinition, unit: !524)
// CHECK:STDOUT: !569 = !DILocation(line: 44, column: 14, scope: !566)
// CHECK:STDOUT: !572 = !DILocation(line: 45, column: 14, scope: !566)
// CHECK:STDOUT: !576 = !DILocation(line: 46, column: 10, scope: !566)
// CHECK:STDOUT: !578 = !DILocation(line: 46, column: 21, scope: !566)
// CHECK:STDOUT: !579 = !DILocation(line: 46, column: 3, scope: !566)
// CHECK:STDOUT: !580 = distinct !DISubprogram(name: "Op", linkageName: "_COp.8ce97e948e8f3b32:core.SubobjectDestroy.Core", scope: null, file: !523, line: 45, type: !28, spFlags: DISPFlagDefinition, unit: !524, retainedNodes: !583)
// CHECK:STDOUT: !581 = !DILocalVariable(arg: 1, scope: !580, type: !7)
// CHECK:STDOUT: !582 = !DILocation(line: 45, column: 14, scope: !580)
// CHECK:STDOUT: !583 = !{!581}
// CHECK:STDOUT: !584 = distinct !DISubprogram(name: "Op", linkageName: "_COp.a50fd899f969e609:core.SubobjectDestroy.Core", scope: null, file: !523, line: 45, type: !28, spFlags: DISPFlagDefinition, unit: !524, retainedNodes: !587)
// CHECK:STDOUT: !585 = !DILocalVariable(arg: 1, scope: !584, type: !7)
// CHECK:STDOUT: !586 = !DILocation(line: 45, column: 14, scope: !584)
// CHECK:STDOUT: !587 = !{!585}
// CHECK:STDOUT: !588 = distinct !DISubprogram(name: "Op", linkageName: "_COp.08d9e38b928ba575:core.SubobjectDestroy.Core", scope: null, file: !523, line: 44, type: !28, spFlags: DISPFlagDefinition, unit: !524, retainedNodes: !591)
// CHECK:STDOUT: !589 = !DILocalVariable(arg: 1, scope: !588, type: !7)
// CHECK:STDOUT: !590 = !DILocation(line: 44, column: 14, scope: !588)
// CHECK:STDOUT: !591 = !{!589}
// CHECK:STDOUT: !592 = distinct !DISubprogram(name: "P", linkageName: "_CP:overload0.Main.867fc9b303a9d4e5", scope: null, file: !523, line: 40, type: !9, spFlags: DISPFlagDefinition, unit: !524, retainedNodes: !598)
// CHECK:STDOUT: !593 = !DILocalVariable(arg: 1, scope: !592, type: !7)
// CHECK:STDOUT: !597 = !DILocation(line: 40, column: 58, scope: !592)
// CHECK:STDOUT: !598 = !{!593}
// CHECK:STDOUT: !599 = distinct !DISubprogram(name: "P", linkageName: "_CP:overload1.Main.931317eeae6ffe17", scope: null, file: !523, line: 41, type: !9, spFlags: DISPFlagDefinition, unit: !524, retainedNodes: !605)
// CHECK:STDOUT: !600 = !DILocalVariable(arg: 1, scope: !599, type: !7)
// CHECK:STDOUT: !604 = !DILocation(line: 41, column: 46, scope: !599)
// CHECK:STDOUT: !605 = !{!600}
// CHECK:STDOUT: !606 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.0ee92c77788c7639", scope: null, file: !38, line: 36, type: !28, spFlags: DISPFlagDefinition, unit: !524, retainedNodes: !612)
// CHECK:STDOUT: !607 = !DILocalVariable(arg: 1, scope: !606, type: !7)
// CHECK:STDOUT: !610 = !DILocation(line: 38, column: 5, scope: !606)
// CHECK:STDOUT: !611 = !DILocation(line: 36, column: 1, scope: !606)
// CHECK:STDOUT: !612 = !{!607}
// CHECK:STDOUT: !613 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.356af3b6aef18564", scope: null, file: !38, line: 36, type: !28, spFlags: DISPFlagDefinition, unit: !524, retainedNodes: !619)
// CHECK:STDOUT: !614 = !DILocalVariable(arg: 1, scope: !613, type: !7)
// CHECK:STDOUT: !617 = !DILocation(line: 38, column: 5, scope: !613)
// CHECK:STDOUT: !618 = !DILocation(line: 36, column: 1, scope: !613)
// CHECK:STDOUT: !619 = !{!614}
// CHECK:STDOUT: !620 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !38, line: 36, type: !335, spFlags: DISPFlagDefinition, unit: !524, retainedNodes: !626)
// CHECK:STDOUT: !621 = !DILocalVariable(arg: 1, scope: !620, type: !6)
// CHECK:STDOUT: !625 = !DILocation(line: 36, column: 1, scope: !620)
// CHECK:STDOUT: !626 = !{!621}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'checked_caller.carbon'
// CHECK:STDOUT: source_filename = "checked_caller.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val = internal constant { i32 } { i32 7 }
// CHECK:STDOUT: @C.val.loc18_21.9 = internal constant { i32 } { i32 7 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CGet.C.Main(ptr %self) #0 !dbg !629 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_36.1.v = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !634
// CHECK:STDOUT:   %.loc14_36.2 = load i32, ptr %.loc14_36.1.v, align 4, !dbg !634
// CHECK:STDOUT:   ret i32 %.loc14_36.2, !dbg !635
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !637 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc18_21.3.temp = alloca { i32 }, align 4, !dbg !640
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc18_21.3.temp), !dbg !640
// CHECK:STDOUT:   %.loc18_21.4.v = getelementptr inbounds nuw { i32 }, ptr %.loc18_21.3.temp, i32 0, i32 0, !dbg !640
// CHECK:STDOUT:   %Caller.call = call i32 @_CCaller.Main.9522ff908e97e267(ptr @C.val.loc18_21.9), !dbg !644
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.356af3b6aef18564(ptr @C.val), !dbg !640
// CHECK:STDOUT:   ret i32 %Caller.call, !dbg !645
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.8ce97e948e8f3b32:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !646 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc18_21.1.v = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !648
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc18_21.1.v), !dbg !648
// CHECK:STDOUT:   ret void, !dbg !648
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.08d9e38b928ba575:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !650 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc18_21.1.v = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !652
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc18_21.1.v), !dbg !652
// CHECK:STDOUT:   ret void, !dbg !652
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CCaller.Main.9522ff908e97e267(ptr %x) #0 !dbg !654 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %CallGet.call = call i32 @_CCallGet.Main.2eb69dd0c58be63c(ptr %x), !dbg !660
// CHECK:STDOUT:   ret i32 %CallGet.call, !dbg !661
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.356af3b6aef18564(ptr %t) #0 !dbg !663 {
// CHECK:STDOUT:   call void @"_COp.08d9e38b928ba575:core.SubobjectDestroy.Core"(ptr %t), !dbg !667
// CHECK:STDOUT:   ret void, !dbg !668
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !670 {
// CHECK:STDOUT:   ret void, !dbg !675
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CCallGet.Main.2eb69dd0c58be63c(ptr %x) #0 !dbg !677 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %C.Get.call = call i32 @_CGet.C.Main(ptr %x), !dbg !682
// CHECK:STDOUT:   ret i32 %C.Get.call, !dbg !683
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!628}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!6, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !27 = !{null, !7}
// CHECK:STDOUT: !28 = !DISubroutineType(types: !27)
// CHECK:STDOUT: !38 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !334 = !{null, !6}
// CHECK:STDOUT: !335 = !DISubroutineType(types: !334)
// CHECK:STDOUT: !627 = !DIFile(filename: "checked_caller.carbon", directory: "")
// CHECK:STDOUT: !628 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !627, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !629 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.C.Main", scope: null, file: !627, line: 14, type: !9, spFlags: DISPFlagDefinition, unit: !628, retainedNodes: !636)
// CHECK:STDOUT: !630 = !DILocalVariable(arg: 1, scope: !629, type: !7)
// CHECK:STDOUT: !634 = !DILocation(line: 14, column: 32, scope: !629)
// CHECK:STDOUT: !635 = !DILocation(line: 14, column: 25, scope: !629)
// CHECK:STDOUT: !636 = !{!630}
// CHECK:STDOUT: !637 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !627, line: 17, type: !11, spFlags: DISPFlagDefinition, unit: !628)
// CHECK:STDOUT: !640 = !DILocation(line: 18, column: 14, scope: !637)
// CHECK:STDOUT: !644 = !DILocation(line: 19, column: 10, scope: !637)
// CHECK:STDOUT: !645 = !DILocation(line: 19, column: 3, scope: !637)
// CHECK:STDOUT: !646 = distinct !DISubprogram(name: "Op", linkageName: "_COp.8ce97e948e8f3b32:core.SubobjectDestroy.Core", scope: null, file: !627, line: 18, type: !28, spFlags: DISPFlagDefinition, unit: !628, retainedNodes: !649)
// CHECK:STDOUT: !647 = !DILocalVariable(arg: 1, scope: !646, type: !7)
// CHECK:STDOUT: !648 = !DILocation(line: 18, column: 14, scope: !646)
// CHECK:STDOUT: !649 = !{!647}
// CHECK:STDOUT: !650 = distinct !DISubprogram(name: "Op", linkageName: "_COp.08d9e38b928ba575:core.SubobjectDestroy.Core", scope: null, file: !627, line: 18, type: !28, spFlags: DISPFlagDefinition, unit: !628, retainedNodes: !653)
// CHECK:STDOUT: !651 = !DILocalVariable(arg: 1, scope: !650, type: !7)
// CHECK:STDOUT: !652 = !DILocation(line: 18, column: 14, scope: !650)
// CHECK:STDOUT: !653 = !{!651}
// CHECK:STDOUT: !654 = distinct !DISubprogram(name: "Caller", linkageName: "_CCaller.Main.9522ff908e97e267", scope: null, file: !627, line: 10, type: !9, spFlags: DISPFlagDefinition, unit: !628, retainedNodes: !662)
// CHECK:STDOUT: !655 = !DILocalVariable(arg: 1, scope: !654, type: !7)
// CHECK:STDOUT: !660 = !DILocation(line: 10, column: 42, scope: !654)
// CHECK:STDOUT: !661 = !DILocation(line: 10, column: 35, scope: !654)
// CHECK:STDOUT: !662 = !{!655}
// CHECK:STDOUT: !663 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.356af3b6aef18564", scope: null, file: !38, line: 36, type: !28, spFlags: DISPFlagDefinition, unit: !628, retainedNodes: !669)
// CHECK:STDOUT: !664 = !DILocalVariable(arg: 1, scope: !663, type: !7)
// CHECK:STDOUT: !667 = !DILocation(line: 38, column: 5, scope: !663)
// CHECK:STDOUT: !668 = !DILocation(line: 36, column: 1, scope: !663)
// CHECK:STDOUT: !669 = !{!664}
// CHECK:STDOUT: !670 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !38, line: 36, type: !335, spFlags: DISPFlagDefinition, unit: !628, retainedNodes: !676)
// CHECK:STDOUT: !671 = !DILocalVariable(arg: 1, scope: !670, type: !6)
// CHECK:STDOUT: !675 = !DILocation(line: 36, column: 1, scope: !670)
// CHECK:STDOUT: !676 = !{!671}
// CHECK:STDOUT: !677 = distinct !DISubprogram(name: "CallGet", linkageName: "_CCallGet.Main.2eb69dd0c58be63c", scope: null, file: !627, line: 8, type: !9, spFlags: DISPFlagDefinition, unit: !628, retainedNodes: !684)
// CHECK:STDOUT: !678 = !DILocalVariable(arg: 1, scope: !677, type: !7)
// CHECK:STDOUT: !682 = !DILocation(line: 8, column: 54, scope: !677)
// CHECK:STDOUT: !683 = !DILocation(line: 8, column: 47, scope: !677)
// CHECK:STDOUT: !684 = !{!678}
// CHECK:STDOUT:
