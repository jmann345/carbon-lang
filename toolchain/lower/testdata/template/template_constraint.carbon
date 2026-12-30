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
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @StructuralOnly.val = internal constant <{ [1 x i8] }> zeroinitializer
// CHECK:STDOUT: @StructuralOnly.val.loc14_28.4 = internal constant <{ [1 x i8] }> zeroinitializer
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
// CHECK:STDOUT:   %.loc14_28.2.temp = alloca <{ [1 x i8] }>, align 1, !dbg !22
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc14_28.2.temp), !dbg !22
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %.loc14_28.2.temp, ptr align 1 @StructuralOnly.val.loc14_28.4, i64 0, i1 false), !dbg !22
// CHECK:STDOUT:   %CallGet.call = call i32 @_CCallGet.Main.acc762887205d10d(ptr @StructuralOnly.val.loc14_28.4), !dbg !26
// CHECK:STDOUT:   ret i32 %CallGet.call, !dbg !27
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CCallGet.Main.acc762887205d10d(ptr %x) #0 !dbg !28 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %StructuralOnly.Get.call = call i32 @_CGet.StructuralOnly.Main(ptr %x), !dbg !33
// CHECK:STDOUT:   ret i32 %StructuralOnly.Get.call, !dbg !34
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
// CHECK:STDOUT: !27 = !DILocation(line: 15, column: 3, scope: !19)
// CHECK:STDOUT: !28 = distinct !DISubprogram(name: "CallGet", linkageName: "_CCallGet.Main.acc762887205d10d", scope: null, file: !4, line: 11, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !35)
// CHECK:STDOUT: !29 = !DILocalVariable(arg: 1, scope: !28, type: !7)
// CHECK:STDOUT: !33 = !DILocation(line: 11, column: 54, scope: !28)
// CHECK:STDOUT: !34 = !DILocation(line: 11, column: 47, scope: !28)
// CHECK:STDOUT: !35 = !{!29}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'compound_nongeneric.carbon'
// CHECK:STDOUT: source_filename = "compound_nongeneric.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val = internal constant <{ [1 x i8] }> zeroinitializer
// CHECK:STDOUT: @C.val.loc15_15.4 = internal constant <{ [1 x i8] }> zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CGet.C.Main(ptr %self) #0 !dbg !38 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 42, !dbg !43
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !45 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc15_15.2.temp = alloca <{ [1 x i8] }>, align 1, !dbg !48
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc15_15.2.temp), !dbg !48
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %.loc15_15.2.temp, ptr align 1 @C.val.loc15_15.4, i64 0, i1 false), !dbg !48
// CHECK:STDOUT:   %C.Get.call = call i32 @_CGet.C.Main(ptr @C.val.loc15_15.4), !dbg !51
// CHECK:STDOUT:   ret i32 %C.Get.call, !dbg !52
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!37}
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
// CHECK:STDOUT: !36 = !DIFile(filename: "compound_nongeneric.carbon", directory: "")
// CHECK:STDOUT: !37 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !36, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !38 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.C.Main", scope: null, file: !36, line: 11, type: !9, spFlags: DISPFlagDefinition, unit: !37, retainedNodes: !44)
// CHECK:STDOUT: !39 = !DILocalVariable(arg: 1, scope: !38, type: !7)
// CHECK:STDOUT: !43 = !DILocation(line: 11, column: 32, scope: !38)
// CHECK:STDOUT: !44 = !{!39}
// CHECK:STDOUT: !45 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !36, line: 14, type: !11, spFlags: DISPFlagDefinition, unit: !37)
// CHECK:STDOUT: !48 = !DILocation(line: 15, column: 14, scope: !45)
// CHECK:STDOUT: !51 = !DILocation(line: 16, column: 10, scope: !45)
// CHECK:STDOUT: !52 = !DILocation(line: 16, column: 3, scope: !45)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'impl_member_alias.carbon'
// CHECK:STDOUT: source_filename = "impl_member_alias.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val = internal constant <{ [1 x i8] }> zeroinitializer
// CHECK:STDOUT: @C.val.loc26_15.4 = internal constant <{ [1 x i8] }> zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CGet.C.Main(ptr %self) #0 !dbg !55 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 4, !dbg !60
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !62 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc26_15.2.temp = alloca <{ [1 x i8] }>, align 1, !dbg !65
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc26_15.2.temp), !dbg !65
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %.loc26_15.2.temp, ptr align 1 @C.val.loc26_15.4, i64 0, i1 false), !dbg !65
// CHECK:STDOUT:   %C.Get.call = call i32 @_CGet.C.Main(ptr @C.val.loc26_15.4), !dbg !68
// CHECK:STDOUT:   ret i32 %C.Get.call, !dbg !69
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!54}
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
// CHECK:STDOUT: !53 = !DIFile(filename: "impl_member_alias.carbon", directory: "")
// CHECK:STDOUT: !54 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !53, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !55 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.C.Main", scope: null, file: !53, line: 18, type: !9, spFlags: DISPFlagDefinition, unit: !54, retainedNodes: !61)
// CHECK:STDOUT: !56 = !DILocalVariable(arg: 1, scope: !55, type: !7)
// CHECK:STDOUT: !60 = !DILocation(line: 18, column: 32, scope: !55)
// CHECK:STDOUT: !61 = !{!56}
// CHECK:STDOUT: !62 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !53, line: 25, type: !11, spFlags: DISPFlagDefinition, unit: !54)
// CHECK:STDOUT: !65 = !DILocation(line: 26, column: 14, scope: !62)
// CHECK:STDOUT: !68 = !DILocation(line: 27, column: 10, scope: !62)
// CHECK:STDOUT: !69 = !DILocation(line: 27, column: 3, scope: !62)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'requirement_through_type_as_value.carbon'
// CHECK:STDOUT: source_filename = "requirement_through_type_as_value.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val = internal constant <{ [1 x i8] }> zeroinitializer
// CHECK:STDOUT: @C.val.loc21_15.4 = internal constant <{ [1 x i8] }> zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CN.C.Main() #0 !dbg !72 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 5, !dbg !75
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !76 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc21_15.2.temp = alloca <{ [1 x i8] }>, align 1, !dbg !79
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc21_15.2.temp), !dbg !79
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %.loc21_15.2.temp, ptr align 1 @C.val.loc21_15.4, i64 0, i1 false), !dbg !79
// CHECK:STDOUT:   %Take.call.loc22_25 = call i32 @_CTake.Main.0746d5ee0eebd3ea(), !dbg !82
// CHECK:STDOUT:   %Take.call.loc22_47 = call i32 @_CTake.Main.0746d5ee0eebd3ea(), !dbg !83
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc22_27 = add i32 %Take.call.loc22_25, %Take.call.loc22_47, !dbg !82
// CHECK:STDOUT:   %Dependent.call = call i32 @_CDependent.Main.1f754281aefef16e(ptr @C.val.loc21_15.4), !dbg !85
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc22_49 = add i32 %Int.as.AddWith.impl.Op.call.loc22_27, %Dependent.call, !dbg !82
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call.loc22_49, !dbg !86
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CTake.Main.0746d5ee0eebd3ea() #0 !dbg !87 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !91
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CDependent.Main.1f754281aefef16e(ptr %x) #0 !dbg !92 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Take.call = call i32 @_CTake.Main.0746d5ee0eebd3ea(), !dbg !97
// CHECK:STDOUT:   ret i32 %Take.call, !dbg !98
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CTake.Main.0746d5ee0eebd3ea, { 0, 2, 1 }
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
// CHECK:STDOUT: !70 = !DIFile(filename: "requirement_through_type_as_value.carbon", directory: "")
// CHECK:STDOUT: !71 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !70, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !72 = distinct !DISubprogram(name: "N", linkageName: "_CN.C.Main", scope: null, file: !70, line: 13, type: !11, spFlags: DISPFlagDefinition, unit: !71)
// CHECK:STDOUT: !75 = !DILocation(line: 13, column: 19, scope: !72)
// CHECK:STDOUT: !76 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !70, line: 20, type: !11, spFlags: DISPFlagDefinition, unit: !71)
// CHECK:STDOUT: !79 = !DILocation(line: 21, column: 14, scope: !76)
// CHECK:STDOUT: !82 = !DILocation(line: 22, column: 10, scope: !76)
// CHECK:STDOUT: !83 = !DILocation(line: 22, column: 29, scope: !76)
// CHECK:STDOUT: !85 = !DILocation(line: 22, column: 51, scope: !76)
// CHECK:STDOUT: !86 = !DILocation(line: 22, column: 3, scope: !76)
// CHECK:STDOUT: !87 = distinct !DISubprogram(name: "Take", linkageName: "_CTake.Main.0746d5ee0eebd3ea", scope: null, file: !70, line: 16, type: !11, spFlags: DISPFlagDefinition, unit: !71)
// CHECK:STDOUT: !91 = !DILocation(line: 16, column: 40, scope: !87)
// CHECK:STDOUT: !92 = distinct !DISubprogram(name: "Dependent", linkageName: "_CDependent.Main.1f754281aefef16e", scope: null, file: !70, line: 18, type: !9, spFlags: DISPFlagDefinition, unit: !71, retainedNodes: !99)
// CHECK:STDOUT: !93 = !DILocalVariable(arg: 1, scope: !92, type: !7)
// CHECK:STDOUT: !97 = !DILocation(line: 18, column: 61, scope: !92)
// CHECK:STDOUT: !98 = !DILocation(line: 18, column: 54, scope: !92)
// CHECK:STDOUT: !99 = !{!93}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'requirement_through_template_instantiation.carbon'
// CHECK:STDOUT: source_filename = "requirement_through_template_instantiation.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @tuple.0df.ea3 = internal constant { {}, {} } zeroinitializer
// CHECK:STDOUT: @tuple.609.loc31_38.5 = internal constant { {}, i32 } { {} zeroinitializer, i32 1 }
// CHECK:STDOUT: @tuple.dd2.f3b = internal constant { {}, {} } zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CN.C.Main() #0 !dbg !102 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 5, !dbg !105
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CGet.C.Main(ptr %self) #0 !dbg !106 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 6, !dbg !111
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !113 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Tuple.call = call i32 @_CTuple.Main.9522ff908e97e267(), !dbg !116
// CHECK:STDOUT:   %Struct.call = call i32 @_CStruct.Main.9522ff908e97e267(), !dbg !117
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc49_19 = add i32 %Tuple.call, %Struct.call, !dbg !116
// CHECK:STDOUT:   %LetTuple.call = call i32 @_CLetTuple.Main.9522ff908e97e267(), !dbg !118
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc49_31 = add i32 %Int.as.AddWith.impl.Op.call.loc49_19, %LetTuple.call, !dbg !116
// CHECK:STDOUT:   %MethodTuple.call = call i32 @_CMethodTuple.Main.9522ff908e97e267(), !dbg !119
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc49_45 = add i32 %Int.as.AddWith.impl.Op.call.loc49_31, %MethodTuple.call, !dbg !116
// CHECK:STDOUT:   %Discard.call = call i32 @_CDiscard.Main.9522ff908e97e267(), !dbg !120
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc49_62 = add i32 %Int.as.AddWith.impl.Op.call.loc49_45, %Discard.call, !dbg !116
// CHECK:STDOUT:   %Box.F.call = call i32 @_CF.Box.Main.9522ff908e97e267(), !dbg !121
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc49_75 = add i32 %Int.as.AddWith.impl.Op.call.loc49_62, %Box.F.call, !dbg !116
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call.loc49_75, !dbg !122
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CTuple.Main.9522ff908e97e267() #0 !dbg !123 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Take.call.5a6 = call i32 @_CTake.Main.7a42fd4a6a2e54c2(ptr @tuple.0df.ea3), !dbg !126
// CHECK:STDOUT:   ret i32 %Take.call.5a6, !dbg !127
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CStruct.Main.9522ff908e97e267() #0 !dbg !128 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Take.call.f49 = call i32 @_CTake.Main.d18c1e6ebd373cf0({ {} } zeroinitializer), !dbg !131
// CHECK:STDOUT:   ret i32 %Take.call.f49, !dbg !132
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CLetTuple.Main.9522ff908e97e267() #0 !dbg !133 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Take.call.03d = call i32 @_CTake.Main.7a42fd4a6a2e54c2(ptr @tuple.609.loc31_38.5), !dbg !139
// CHECK:STDOUT:   ret i32 %Take.call.03d, !dbg !140
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CMethodTuple.Main.9522ff908e97e267() #0 !dbg !141 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Take.call.435 = call i32 @_CTake.Main.7a42fd4a6a2e54c2(ptr @tuple.dd2.f3b), !dbg !144
// CHECK:STDOUT:   ret i32 %Take.call.435, !dbg !145
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CDiscard.Main.9522ff908e97e267() #0 !dbg !146 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 0, !dbg !149
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CF.Box.Main.9522ff908e97e267() #0 !dbg !150 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Take.call.d83 = call i32 @_CTake.Main.7a42fd4a6a2e54c2(ptr @tuple.0df.ea3), !dbg !153
// CHECK:STDOUT:   ret i32 %Take.call.d83, !dbg !154
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CTake.Main.7a42fd4a6a2e54c2(ptr %f) #0 !dbg !155 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !160
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CTake.Main.d18c1e6ebd373cf0({ {} } %f) #0 !dbg !162 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !167
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CTake.Main.7a42fd4a6a2e54c2, { 3, 1, 0, 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!101}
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
// CHECK:STDOUT: !100 = !DIFile(filename: "requirement_through_template_instantiation.carbon", directory: "")
// CHECK:STDOUT: !101 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !100, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !102 = distinct !DISubprogram(name: "N", linkageName: "_CN.C.Main", scope: null, file: !100, line: 20, type: !11, spFlags: DISPFlagDefinition, unit: !101)
// CHECK:STDOUT: !105 = !DILocation(line: 20, column: 19, scope: !102)
// CHECK:STDOUT: !106 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.C.Main", scope: null, file: !100, line: 21, type: !9, spFlags: DISPFlagDefinition, unit: !101, retainedNodes: !112)
// CHECK:STDOUT: !107 = !DILocalVariable(arg: 1, scope: !106, type: !7)
// CHECK:STDOUT: !111 = !DILocation(line: 21, column: 32, scope: !106)
// CHECK:STDOUT: !112 = !{!107}
// CHECK:STDOUT: !113 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !100, line: 48, type: !11, spFlags: DISPFlagDefinition, unit: !101)
// CHECK:STDOUT: !116 = !DILocation(line: 49, column: 10, scope: !113)
// CHECK:STDOUT: !117 = !DILocation(line: 49, column: 21, scope: !113)
// CHECK:STDOUT: !118 = !DILocation(line: 49, column: 33, scope: !113)
// CHECK:STDOUT: !119 = !DILocation(line: 49, column: 47, scope: !113)
// CHECK:STDOUT: !120 = !DILocation(line: 49, column: 64, scope: !113)
// CHECK:STDOUT: !121 = !DILocation(line: 50, column: 10, scope: !113)
// CHECK:STDOUT: !122 = !DILocation(line: 49, column: 3, scope: !113)
// CHECK:STDOUT: !123 = distinct !DISubprogram(name: "Tuple", linkageName: "_CTuple.Main.9522ff908e97e267", scope: null, file: !100, line: 26, type: !11, spFlags: DISPFlagDefinition, unit: !101)
// CHECK:STDOUT: !126 = !DILocation(line: 26, column: 44, scope: !123)
// CHECK:STDOUT: !127 = !DILocation(line: 26, column: 37, scope: !123)
// CHECK:STDOUT: !128 = distinct !DISubprogram(name: "Struct", linkageName: "_CStruct.Main.9522ff908e97e267", scope: null, file: !100, line: 28, type: !11, spFlags: DISPFlagDefinition, unit: !101)
// CHECK:STDOUT: !131 = !DILocation(line: 28, column: 45, scope: !128)
// CHECK:STDOUT: !132 = !DILocation(line: 28, column: 38, scope: !128)
// CHECK:STDOUT: !133 = distinct !DISubprogram(name: "LetTuple", linkageName: "_CLetTuple.Main.9522ff908e97e267", scope: null, file: !100, line: 30, type: !11, spFlags: DISPFlagDefinition, unit: !101)
// CHECK:STDOUT: !139 = !DILocation(line: 32, column: 10, scope: !133)
// CHECK:STDOUT: !140 = !DILocation(line: 32, column: 3, scope: !133)
// CHECK:STDOUT: !141 = distinct !DISubprogram(name: "MethodTuple", linkageName: "_CMethodTuple.Main.9522ff908e97e267", scope: null, file: !100, line: 35, type: !11, spFlags: DISPFlagDefinition, unit: !101)
// CHECK:STDOUT: !144 = !DILocation(line: 35, column: 50, scope: !141)
// CHECK:STDOUT: !145 = !DILocation(line: 35, column: 43, scope: !141)
// CHECK:STDOUT: !146 = distinct !DISubprogram(name: "Discard", linkageName: "_CDiscard.Main.9522ff908e97e267", scope: null, file: !100, line: 37, type: !11, spFlags: DISPFlagDefinition, unit: !101)
// CHECK:STDOUT: !149 = !DILocation(line: 41, column: 3, scope: !146)
// CHECK:STDOUT: !150 = distinct !DISubprogram(name: "F", linkageName: "_CF.Box.Main.9522ff908e97e267", scope: null, file: !100, line: 45, type: !11, spFlags: DISPFlagDefinition, unit: !101)
// CHECK:STDOUT: !153 = !DILocation(line: 45, column: 26, scope: !150)
// CHECK:STDOUT: !154 = !DILocation(line: 45, column: 19, scope: !150)
// CHECK:STDOUT: !155 = distinct !DISubprogram(name: "Take", linkageName: "_CTake.Main.7a42fd4a6a2e54c2", scope: null, file: !100, line: 24, type: !9, spFlags: DISPFlagDefinition, unit: !101, retainedNodes: !161)
// CHECK:STDOUT: !156 = !DILocalVariable(arg: 1, scope: !155, type: !7)
// CHECK:STDOUT: !160 = !DILocation(line: 24, column: 40, scope: !155)
// CHECK:STDOUT: !161 = !{!156}
// CHECK:STDOUT: !162 = distinct !DISubprogram(name: "Take", linkageName: "_CTake.Main.d18c1e6ebd373cf0", scope: null, file: !100, line: 24, type: !9, spFlags: DISPFlagDefinition, unit: !101, retainedNodes: !168)
// CHECK:STDOUT: !163 = !DILocalVariable(arg: 1, scope: !162, type: !7)
// CHECK:STDOUT: !167 = !DILocation(line: 24, column: 40, scope: !162)
// CHECK:STDOUT: !168 = !{!163}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'requirement_typeof.carbon'
// CHECK:STDOUT: source_filename = "requirement_typeof.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @array.9fb.loc41_3.1 = internal constant [0 x {}] zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CN.C.Main() #0 !dbg !189 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 2, !dbg !192
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CF.e0835352bb8c8fb7:Z.Main"() #0 !dbg !193 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 9, !dbg !196
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CPointer.Main(ptr %p) #0 !dbg !197 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 3, !dbg !202
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CWrapped.Main(ptr %w) #0 !dbg !204 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !207
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUpstream.Main() #0 !dbg !209 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !211
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CSatisfied.Main() #0 !dbg !212 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !216
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !217 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CUpstream.Main(), !dbg !220
// CHECK:STDOUT:   %HasN.WithSelf.N.requirement.type.as.Z.impl.F.call = call i32 @"_CF.e0835352bb8c8fb7:Z.Main"(), !dbg !221
// CHECK:STDOUT:   %Generic.call = call i32 @_CGeneric.Main.084a2801e0f5d754({} zeroinitializer), !dbg !222
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc51_33 = add i32 %HasN.WithSelf.N.requirement.type.as.Z.impl.F.call, %Generic.call, !dbg !221
// CHECK:STDOUT:   %Satisfied.call = call i32 @_CSatisfied.Main(), !dbg !223
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc51_46 = add i32 %Int.as.AddWith.impl.Op.call.loc51_33, %Satisfied.call, !dbg !221
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call.loc51_46, !dbg !224
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGeneric.Main.084a2801e0f5d754({} %x) #0 !dbg !225 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.var = alloca [0 x {}], align 1, !dbg !230
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %a.var), !dbg !230
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %a.var, ptr align 1 @array.9fb.loc41_3.1, i64 0, i1 false), !dbg !230
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.d21c1ed674628a64(ptr %a.var), !dbg !230
// CHECK:STDOUT:   ret i32 4, !dbg !232
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.d21c1ed674628a64(ptr %t) #0 !dbg !235 {
// CHECK:STDOUT:   ret void, !dbg !240
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!184}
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
// CHECK:STDOUT: !183 = !DIFile(filename: "requirement_typeof.carbon", directory: "")
// CHECK:STDOUT: !184 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !183, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !185 = !{null, !7}
// CHECK:STDOUT: !186 = !DISubroutineType(types: !185)
// CHECK:STDOUT: !187 = !{null}
// CHECK:STDOUT: !188 = !DISubroutineType(types: !187)
// CHECK:STDOUT: !189 = distinct !DISubprogram(name: "N", linkageName: "_CN.C.Main", scope: null, file: !183, line: 25, type: !11, spFlags: DISPFlagDefinition, unit: !184)
// CHECK:STDOUT: !192 = !DILocation(line: 25, column: 19, scope: !189)
// CHECK:STDOUT: !193 = distinct !DISubprogram(name: "F", linkageName: "_CF.e0835352bb8c8fb7:Z.Main", scope: null, file: !183, line: 33, type: !11, spFlags: DISPFlagDefinition, unit: !184)
// CHECK:STDOUT: !196 = !DILocation(line: 33, column: 19, scope: !193)
// CHECK:STDOUT: !197 = distinct !DISubprogram(name: "Pointer", linkageName: "_CPointer.Main", scope: null, file: !183, line: 36, type: !9, spFlags: DISPFlagDefinition, unit: !184, retainedNodes: !203)
// CHECK:STDOUT: !198 = !DILocalVariable(arg: 1, scope: !197, type: !7)
// CHECK:STDOUT: !202 = !DILocation(line: 36, column: 48, scope: !197)
// CHECK:STDOUT: !203 = !{!198}
// CHECK:STDOUT: !204 = distinct !DISubprogram(name: "Wrapped", linkageName: "_CWrapped.Main", scope: null, file: !183, line: 38, type: !186, spFlags: DISPFlagDefinition, unit: !184, retainedNodes: !208)
// CHECK:STDOUT: !205 = !DILocalVariable(arg: 1, scope: !204, type: !7)
// CHECK:STDOUT: !207 = !DILocation(line: 38, column: 1, scope: !204)
// CHECK:STDOUT: !208 = !{!205}
// CHECK:STDOUT: !209 = distinct !DISubprogram(name: "Upstream", linkageName: "_CUpstream.Main", scope: null, file: !183, line: 45, type: !188, spFlags: DISPFlagDefinition, unit: !184)
// CHECK:STDOUT: !211 = !DILocation(line: 45, column: 1, scope: !209)
// CHECK:STDOUT: !212 = distinct !DISubprogram(name: "Satisfied", linkageName: "_CSatisfied.Main", scope: null, file: !183, line: 47, type: !11, spFlags: DISPFlagDefinition, unit: !184)
// CHECK:STDOUT: !216 = !DILocation(line: 47, column: 53, scope: !212)
// CHECK:STDOUT: !217 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !183, line: 49, type: !11, spFlags: DISPFlagDefinition, unit: !184)
// CHECK:STDOUT: !220 = !DILocation(line: 50, column: 3, scope: !217)
// CHECK:STDOUT: !221 = !DILocation(line: 51, column: 10, scope: !217)
// CHECK:STDOUT: !222 = !DILocation(line: 51, column: 35, scope: !217)
// CHECK:STDOUT: !223 = !DILocation(line: 51, column: 48, scope: !217)
// CHECK:STDOUT: !224 = !DILocation(line: 51, column: 3, scope: !217)
// CHECK:STDOUT: !225 = distinct !DISubprogram(name: "Generic", linkageName: "_CGeneric.Main.084a2801e0f5d754", scope: null, file: !183, line: 40, type: !9, spFlags: DISPFlagDefinition, unit: !184, retainedNodes: !233)
// CHECK:STDOUT: !226 = !DILocalVariable(arg: 1, scope: !225, type: !7)
// CHECK:STDOUT: !230 = !DILocation(line: 41, column: 3, scope: !225)
// CHECK:STDOUT: !232 = !DILocation(line: 42, column: 3, scope: !225)
// CHECK:STDOUT: !233 = !{!226}
// CHECK:STDOUT: !234 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !235 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.d21c1ed674628a64", scope: null, file: !234, line: 32, type: !186, spFlags: DISPFlagDefinition, unit: !184, retainedNodes: !241)
// CHECK:STDOUT: !236 = !DILocalVariable(arg: 1, scope: !235, type: !7)
// CHECK:STDOUT: !240 = !DILocation(line: 32, column: 1, scope: !235)
// CHECK:STDOUT: !241 = !{!236}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'requirement_typeof_object.carbon'
// CHECK:STDOUT: source_filename = "requirement_typeof_object.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CM.e0835352bb8c8fb7:Z.Main"(ptr %self) #0 !dbg !246 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 4, !dbg !251
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CN.C.Main() #0 !dbg !253 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 5, !dbg !256
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeW.Main(ptr sret({ {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }) %return) #0 !dbg !257 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc54_4.x = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !263
// CHECK:STDOUT:   store i32 3, ptr %.loc54_4.x, align 4, !dbg !263
// CHECK:STDOUT:   ret void, !dbg !264
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CRef.Main(ptr %f) #0 !dbg !265 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 2, !dbg !270
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !272 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %w.var = alloca { {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }, align 4, !dbg !275
// CHECK:STDOUT:   %.loc74_9.1.temp = alloca { {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }, align 4, !dbg !279
// CHECK:STDOUT:   %b.var = alloca { {}, i32 }, align 4, !dbg !280
// CHECK:STDOUT:   %.loc76_15.1.temp = alloca { {}, { {}, i32 }, { {}, i32 }, [2 x {}], i32 }, align 4, !dbg !283
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %w.var), !dbg !275
// CHECK:STDOUT:   %.loc72_4.x = getelementptr inbounds nuw i8, ptr %w.var, i64 8, !dbg !277
// CHECK:STDOUT:   store i32 3, ptr %.loc72_4.x, align 4, !dbg !277
// CHECK:STDOUT:   %.loc73.f = getelementptr inbounds nuw i8, ptr %w.var, i64 0, !dbg !278
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc74_9.1.temp), !dbg !279
// CHECK:STDOUT:   call void @_CMakeW.Main(ptr %.loc74_9.1.temp), !dbg !279
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !280
// CHECK:STDOUT:   %.loc76_4.k = getelementptr inbounds nuw i8, ptr %b.var, i64 0, !dbg !282
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc76_15.1.temp), !dbg !283
// CHECK:STDOUT:   call void @_CMakeW.Main(ptr %.loc76_15.1.temp), !dbg !283
// CHECK:STDOUT:   %.loc76_16.1.x = getelementptr inbounds nuw i8, ptr %.loc76_15.1.temp, i64 8, !dbg !283
// CHECK:STDOUT:   %.loc76_16.2 = load i32, ptr %.loc76_16.1.x, align 4, !dbg !283
// CHECK:STDOUT:   store i32 %.loc76_16.2, ptr %.loc76_4.k, align 4, !dbg !282
// CHECK:STDOUT:   %.loc77.f = getelementptr inbounds nuw i8, ptr %w.var, i64 0, !dbg !284
// CHECK:STDOUT:   call void @_CLetValue.Main.38cd88cb523e97ca(ptr %.loc77.f), !dbg !286
// CHECK:STDOUT:   %.loc78_11.1.x = getelementptr inbounds nuw i8, ptr %w.var, i64 8, !dbg !287
// CHECK:STDOUT:   %.loc78_17.1.k = getelementptr inbounds nuw i8, ptr %b.var, i64 0, !dbg !288
// CHECK:STDOUT:   %.loc78_11.2 = load i32, ptr %.loc78_11.1.x, align 4, !dbg !287
// CHECK:STDOUT:   %.loc78_17.2 = load i32, ptr %.loc78_17.1.k, align 4, !dbg !288
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc78_14 = add i32 %.loc78_11.2, %.loc78_17.2, !dbg !287
// CHECK:STDOUT:   %D.call = call i32 @_CD.Main.e4aa232dd0710b97(ptr %w.var), !dbg !291
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc78_20 = add i32 %Int.as.AddWith.impl.Op.call.loc78_14, %D.call, !dbg !287
// CHECK:STDOUT:   %.loc78_39.f = getelementptr inbounds nuw i8, ptr %w.var, i64 0, !dbg !292
// CHECK:STDOUT:   %Ref.call = call i32 @_CRef.Main(ptr %.loc78_39.f), !dbg !294
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc78_28 = add i32 %Int.as.AddWith.impl.Op.call.loc78_20, %Ref.call, !dbg !287
// CHECK:STDOUT:   %.loc78_46.f = getelementptr inbounds nuw i8, ptr %w.var, i64 0, !dbg !295
// CHECK:STDOUT:   %HasN.WithSelf.N.requirement.type.as.Z.impl.M.call.loc78_55 = call i32 @"_CM.e0835352bb8c8fb7:Z.Main"(ptr %.loc78_46.f), !dbg !295
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc78_43 = add i32 %Int.as.AddWith.impl.Op.call.loc78_28, %HasN.WithSelf.N.requirement.type.as.Z.impl.M.call.loc78_55, !dbg !287
// CHECK:STDOUT:   %.loc78_60.t = getelementptr inbounds nuw i8, ptr %w.var, i64 0, !dbg !296
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc78_60.t, i64 0, !dbg !296
// CHECK:STDOUT:   %HasN.WithSelf.N.requirement.type.as.Z.impl.M.call.loc78_71 = call i32 @"_CM.e0835352bb8c8fb7:Z.Main"(ptr %tuple.elem0.tuple.elem), !dbg !296
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc78_57 = add i32 %Int.as.AddWith.impl.Op.call.loc78_43, %HasN.WithSelf.N.requirement.type.as.Z.impl.M.call.loc78_71, !dbg !287
// CHECK:STDOUT:   %.loc79_17.f = getelementptr inbounds nuw i8, ptr %w.var, i64 0, !dbg !297
// CHECK:STDOUT:   %Pass.call = call i32 @_CPass.Main.38cd88cb523e97ca(ptr %.loc79_17.f), !dbg !299
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc78_73 = add i32 %Int.as.AddWith.impl.Op.call.loc78_57, %Pass.call, !dbg !287
// CHECK:STDOUT:   %.loc79_27.f = getelementptr inbounds nuw i8, ptr %w.var, i64 0, !dbg !300
// CHECK:STDOUT:   %C.N.call = call i32 @_CN.C.Main(), !dbg !301
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc79 = add i32 %Int.as.AddWith.impl.Op.call.loc78_73, %C.N.call, !dbg !287
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call.loc79, !dbg !302
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CLetValue.Main.38cd88cb523e97ca(ptr %p) #0 !dbg !303 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !310
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CD.Main.e4aa232dd0710b97(ptr %p) #0 !dbg !312 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !317
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CPass.Main.38cd88cb523e97ca(ptr %p) #0 !dbg !319 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Take.call = call i32 @_CTake.Main.38cd88cb523e97ca(), !dbg !326
// CHECK:STDOUT:   ret i32 %Take.call, !dbg !327
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CTake.Main.38cd88cb523e97ca() #0 !dbg !329 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !333
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!243}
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
// CHECK:STDOUT: !185 = !{null, !7}
// CHECK:STDOUT: !186 = !DISubroutineType(types: !185)
// CHECK:STDOUT: !242 = !DIFile(filename: "requirement_typeof_object.carbon", directory: "")
// CHECK:STDOUT: !243 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !242, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !244 = !{!7}
// CHECK:STDOUT: !245 = !DISubroutineType(types: !244)
// CHECK:STDOUT: !246 = distinct !DISubprogram(name: "M", linkageName: "_CM.e0835352bb8c8fb7:Z.Main", scope: null, file: !242, line: 28, type: !9, spFlags: DISPFlagDefinition, unit: !243, retainedNodes: !252)
// CHECK:STDOUT: !247 = !DILocalVariable(arg: 1, scope: !246, type: !7)
// CHECK:STDOUT: !251 = !DILocation(line: 28, column: 34, scope: !246)
// CHECK:STDOUT: !252 = !{!247}
// CHECK:STDOUT: !253 = distinct !DISubprogram(name: "N", linkageName: "_CN.C.Main", scope: null, file: !242, line: 32, type: !11, spFlags: DISPFlagDefinition, unit: !243)
// CHECK:STDOUT: !256 = !DILocation(line: 32, column: 19, scope: !253)
// CHECK:STDOUT: !257 = distinct !DISubprogram(name: "MakeW", linkageName: "_CMakeW.Main", scope: null, file: !242, line: 52, type: !245, spFlags: DISPFlagDefinition, unit: !243)
// CHECK:STDOUT: !263 = !DILocation(line: 54, column: 3, scope: !257)
// CHECK:STDOUT: !264 = !DILocation(line: 55, column: 3, scope: !257)
// CHECK:STDOUT: !265 = distinct !DISubprogram(name: "Ref", linkageName: "_CRef.Main", scope: null, file: !242, line: 60, type: !9, spFlags: DISPFlagDefinition, unit: !243, retainedNodes: !271)
// CHECK:STDOUT: !266 = !DILocalVariable(arg: 1, scope: !265, type: !7)
// CHECK:STDOUT: !270 = !DILocation(line: 60, column: 47, scope: !265)
// CHECK:STDOUT: !271 = !{!266}
// CHECK:STDOUT: !272 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !242, line: 70, type: !11, spFlags: DISPFlagDefinition, unit: !243)
// CHECK:STDOUT: !275 = !DILocation(line: 71, column: 3, scope: !272)
// CHECK:STDOUT: !277 = !DILocation(line: 72, column: 3, scope: !272)
// CHECK:STDOUT: !278 = !DILocation(line: 73, column: 3, scope: !272)
// CHECK:STDOUT: !279 = !DILocation(line: 74, column: 3, scope: !272)
// CHECK:STDOUT: !280 = !DILocation(line: 75, column: 3, scope: !272)
// CHECK:STDOUT: !282 = !DILocation(line: 76, column: 3, scope: !272)
// CHECK:STDOUT: !283 = !DILocation(line: 76, column: 9, scope: !272)
// CHECK:STDOUT: !284 = !DILocation(line: 77, column: 13, scope: !272)
// CHECK:STDOUT: !286 = !DILocation(line: 77, column: 3, scope: !272)
// CHECK:STDOUT: !287 = !DILocation(line: 78, column: 10, scope: !272)
// CHECK:STDOUT: !288 = !DILocation(line: 78, column: 16, scope: !272)
// CHECK:STDOUT: !291 = !DILocation(line: 78, column: 22, scope: !272)
// CHECK:STDOUT: !292 = !DILocation(line: 78, column: 38, scope: !272)
// CHECK:STDOUT: !294 = !DILocation(line: 78, column: 30, scope: !272)
// CHECK:STDOUT: !295 = !DILocation(line: 78, column: 45, scope: !272)
// CHECK:STDOUT: !296 = !DILocation(line: 78, column: 59, scope: !272)
// CHECK:STDOUT: !297 = !DILocation(line: 79, column: 16, scope: !272)
// CHECK:STDOUT: !299 = !DILocation(line: 79, column: 10, scope: !272)
// CHECK:STDOUT: !300 = !DILocation(line: 79, column: 26, scope: !272)
// CHECK:STDOUT: !301 = !DILocation(line: 79, column: 23, scope: !272)
// CHECK:STDOUT: !302 = !DILocation(line: 78, column: 3, scope: !272)
// CHECK:STDOUT: !303 = distinct !DISubprogram(name: "LetValue", linkageName: "_CLetValue.Main.38cd88cb523e97ca", scope: null, file: !242, line: 66, type: !186, spFlags: DISPFlagDefinition, unit: !243, retainedNodes: !311)
// CHECK:STDOUT: !304 = !DILocalVariable(arg: 1, scope: !303, type: !7)
// CHECK:STDOUT: !310 = !DILocation(line: 66, column: 1, scope: !303)
// CHECK:STDOUT: !311 = !{!304}
// CHECK:STDOUT: !312 = distinct !DISubprogram(name: "D", linkageName: "_CD.Main.e4aa232dd0710b97", scope: null, file: !242, line: 58, type: !9, spFlags: DISPFlagDefinition, unit: !243, retainedNodes: !318)
// CHECK:STDOUT: !313 = !DILocalVariable(arg: 1, scope: !312, type: !7)
// CHECK:STDOUT: !317 = !DILocation(line: 58, column: 46, scope: !312)
// CHECK:STDOUT: !318 = !{!313}
// CHECK:STDOUT: !319 = distinct !DISubprogram(name: "Pass", linkageName: "_CPass.Main.38cd88cb523e97ca", scope: null, file: !242, line: 64, type: !9, spFlags: DISPFlagDefinition, unit: !243, retainedNodes: !328)
// CHECK:STDOUT: !320 = !DILocalVariable(arg: 1, scope: !319, type: !7)
// CHECK:STDOUT: !326 = !DILocation(line: 64, column: 41, scope: !319)
// CHECK:STDOUT: !327 = !DILocation(line: 64, column: 34, scope: !319)
// CHECK:STDOUT: !328 = !{!320}
// CHECK:STDOUT: !329 = distinct !DISubprogram(name: "Take", linkageName: "_CTake.Main.38cd88cb523e97ca", scope: null, file: !242, line: 62, type: !11, spFlags: DISPFlagDefinition, unit: !243)
// CHECK:STDOUT: !333 = !DILocation(line: 62, column: 40, scope: !329)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'require_self_argument.carbon'
// CHECK:STDOUT: source_filename = "require_self_argument.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val = internal constant { i32 } { i32 1 }
// CHECK:STDOUT: @C.val.loc41_21.7 = internal constant { i32 } { i32 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CGet.C.Main(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !338 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc28_40.1.v = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !343
// CHECK:STDOUT:   %.loc28_40.2 = load i32, ptr %.loc28_40.1.v, align 4, !dbg !343
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc28_40.2, 1, !dbg !343
// CHECK:STDOUT:   %.loc28_46.2.v = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !344
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %.loc28_46.2.v, align 4, !dbg !344
// CHECK:STDOUT:   ret void, !dbg !345
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CV.C.Main(ptr %self) #0 !dbg !347 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc29_34.1.v = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !352
// CHECK:STDOUT:   %.loc29_34.2 = load i32, ptr %.loc29_34.1.v, align 4, !dbg !352
// CHECK:STDOUT:   ret i32 %.loc29_34.2, !dbg !353
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CDo.C.Main:Conv.9522ff908e97e267.Main"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !355 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc33_39.1.v = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !360
// CHECK:STDOUT:   %.loc33_39.2 = load i32, ptr %.loc33_39.1.v, align 4, !dbg !360
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc33_39.2, 2, !dbg !360
// CHECK:STDOUT:   %.loc33_45.2.v = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !361
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %.loc33_45.2.v, align 4, !dbg !361
// CHECK:STDOUT:   ret void, !dbg !362
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !364 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc41_21.3.temp = alloca { i32 }, align 4, !dbg !367
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc41_21.3.temp), !dbg !367
// CHECK:STDOUT:   %.loc41_21.4.v = getelementptr inbounds nuw i8, ptr %.loc41_21.3.temp, i64 0, !dbg !367
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc41_21.3.temp, ptr align 4 @C.val.loc41_21.7, i64 4, i1 false), !dbg !367
// CHECK:STDOUT:   %CallDo.call = call i32 @_CCallDo.Main.865a7088b17be8ef(ptr @C.val.loc41_21.7), !dbg !371
// CHECK:STDOUT:   %CallGet.call = call i32 @_CCallGet.Main.f98cb52724befaf4(ptr @C.val.loc41_21.7), !dbg !373
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %CallDo.call, %CallGet.call, !dbg !371
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !374
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CCallDo.Main.865a7088b17be8ef(ptr %x) #0 !dbg !375 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.29d69a.2.temp = alloca { i32 }, align 4, !dbg !380
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.29d69a.2.temp), !dbg !380
// CHECK:STDOUT:   call void @"_CDo.C.Main:Conv.9522ff908e97e267.Main"(ptr %.29d69a.2.temp, ptr %x), !dbg !380
// CHECK:STDOUT:   %C.V.call.c95 = call i32 @_CV.C.Main(ptr %.29d69a.2.temp), !dbg !380
// CHECK:STDOUT:   ret i32 %C.V.call.c95, !dbg !381
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CCallGet.Main.f98cb52724befaf4(ptr %x) #0 !dbg !383 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.29d69a.1.temp = alloca { i32 }, align 4, !dbg !388
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.29d69a.1.temp), !dbg !388
// CHECK:STDOUT:   call void @_CGet.C.Main(ptr %.29d69a.1.temp, ptr %x), !dbg !388
// CHECK:STDOUT:   %C.V.call.385 = call i32 @_CV.C.Main(ptr %.29d69a.1.temp), !dbg !388
// CHECK:STDOUT:   ret i32 %C.V.call.385, !dbg !389
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!335}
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
// CHECK:STDOUT: !334 = !DIFile(filename: "require_self_argument.carbon", directory: "")
// CHECK:STDOUT: !335 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !334, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !336 = !{!7, !7}
// CHECK:STDOUT: !337 = !DISubroutineType(types: !336)
// CHECK:STDOUT: !338 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.C.Main", scope: null, file: !334, line: 28, type: !337, spFlags: DISPFlagDefinition, unit: !335, retainedNodes: !346)
// CHECK:STDOUT: !339 = !DILocalVariable(arg: 1, scope: !338, type: !7)
// CHECK:STDOUT: !343 = !DILocation(line: 28, column: 36, scope: !338)
// CHECK:STDOUT: !344 = !DILocation(line: 28, column: 30, scope: !338)
// CHECK:STDOUT: !345 = !DILocation(line: 28, column: 23, scope: !338)
// CHECK:STDOUT: !346 = !{!339}
// CHECK:STDOUT: !347 = distinct !DISubprogram(name: "V", linkageName: "_CV.C.Main", scope: null, file: !334, line: 29, type: !9, spFlags: DISPFlagDefinition, unit: !335, retainedNodes: !354)
// CHECK:STDOUT: !348 = !DILocalVariable(arg: 1, scope: !347, type: !7)
// CHECK:STDOUT: !352 = !DILocation(line: 29, column: 30, scope: !347)
// CHECK:STDOUT: !353 = !DILocation(line: 29, column: 23, scope: !347)
// CHECK:STDOUT: !354 = !{!348}
// CHECK:STDOUT: !355 = distinct !DISubprogram(name: "Do", linkageName: "_CDo.C.Main:Conv.9522ff908e97e267.Main", scope: null, file: !334, line: 33, type: !337, spFlags: DISPFlagDefinition, unit: !335, retainedNodes: !363)
// CHECK:STDOUT: !356 = !DILocalVariable(arg: 1, scope: !355, type: !7)
// CHECK:STDOUT: !360 = !DILocation(line: 33, column: 35, scope: !355)
// CHECK:STDOUT: !361 = !DILocation(line: 33, column: 29, scope: !355)
// CHECK:STDOUT: !362 = !DILocation(line: 33, column: 22, scope: !355)
// CHECK:STDOUT: !363 = !{!356}
// CHECK:STDOUT: !364 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !334, line: 40, type: !11, spFlags: DISPFlagDefinition, unit: !335)
// CHECK:STDOUT: !367 = !DILocation(line: 41, column: 14, scope: !364)
// CHECK:STDOUT: !371 = !DILocation(line: 42, column: 10, scope: !364)
// CHECK:STDOUT: !373 = !DILocation(line: 42, column: 22, scope: !364)
// CHECK:STDOUT: !374 = !DILocation(line: 42, column: 3, scope: !364)
// CHECK:STDOUT: !375 = distinct !DISubprogram(name: "CallDo", linkageName: "_CCallDo.Main.865a7088b17be8ef", scope: null, file: !334, line: 36, type: !9, spFlags: DISPFlagDefinition, unit: !335, retainedNodes: !382)
// CHECK:STDOUT: !376 = !DILocalVariable(arg: 1, scope: !375, type: !7)
// CHECK:STDOUT: !380 = !DILocation(line: 36, column: 55, scope: !375)
// CHECK:STDOUT: !381 = !DILocation(line: 36, column: 48, scope: !375)
// CHECK:STDOUT: !382 = !{!376}
// CHECK:STDOUT: !383 = distinct !DISubprogram(name: "CallGet", linkageName: "_CCallGet.Main.f98cb52724befaf4", scope: null, file: !334, line: 38, type: !9, spFlags: DISPFlagDefinition, unit: !335, retainedNodes: !390)
// CHECK:STDOUT: !384 = !DILocalVariable(arg: 1, scope: !383, type: !7)
// CHECK:STDOUT: !388 = !DILocation(line: 38, column: 55, scope: !383)
// CHECK:STDOUT: !389 = !DILocation(line: 38, column: 48, scope: !383)
// CHECK:STDOUT: !390 = !{!384}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'overload_probe_require.carbon'
// CHECK:STDOUT: source_filename = "overload_probe_require.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val = internal constant { i32 } { i32 3 }
// CHECK:STDOUT: @D.val = internal constant { i32 } { i32 3 }
// CHECK:STDOUT: @C.val.loc44_21.7 = internal constant { i32 } { i32 3 }
// CHECK:STDOUT: @D.val.loc45_21.7 = internal constant { i32 } { i32 3 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CK.C.Main:J.Main"(ptr %self) #0 !dbg !393 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc28_36.1.v = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !398
// CHECK:STDOUT:   %.loc28_36.2 = load i32, ptr %.loc28_36.1.v, align 4, !dbg !398
// CHECK:STDOUT:   ret i32 %.loc28_36.2, !dbg !399
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CWrap.C.Main(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !401 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc30_46.1.v = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !406
// CHECK:STDOUT:   %.loc30_46.2 = load i32, ptr %.loc30_46.1.v, align 4, !dbg !406
// CHECK:STDOUT:   %.loc30_48.2.k = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !407
// CHECK:STDOUT:   store i32 %.loc30_46.2, ptr %.loc30_48.2.k, align 4, !dbg !407
// CHECK:STDOUT:   ret void, !dbg !408
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CV.C.Main(ptr %self) #0 !dbg !410 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc31_34.1.v = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !415
// CHECK:STDOUT:   %.loc31_34.2 = load i32, ptr %.loc31_34.1.v, align 4, !dbg !415
// CHECK:STDOUT:   ret i32 %.loc31_34.2, !dbg !416
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CWrap.D.Main(ptr %self) #0 !dbg !418 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc36_37.1.v = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !423
// CHECK:STDOUT:   %.loc36_37.2 = load i32, ptr %.loc36_37.1.v, align 4, !dbg !423
// CHECK:STDOUT:   ret i32 %.loc36_37.2, !dbg !424
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CV.D.Main(ptr %self) #0 !dbg !426 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc37_34.1.v = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !431
// CHECK:STDOUT:   %.loc37_34.2 = load i32, ptr %.loc37_34.1.v, align 4, !dbg !431
// CHECK:STDOUT:   ret i32 %.loc37_34.2, !dbg !432
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !434 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc44_21.3.temp = alloca { i32 }, align 4, !dbg !437
// CHECK:STDOUT:   %.loc45_21.3.temp = alloca { i32 }, align 4, !dbg !440
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc44_21.3.temp), !dbg !437
// CHECK:STDOUT:   %.loc44_21.4.v = getelementptr inbounds nuw i8, ptr %.loc44_21.3.temp, i64 0, !dbg !437
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc44_21.3.temp, ptr align 4 @C.val.loc44_21.7, i64 4, i1 false), !dbg !437
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc45_21.3.temp), !dbg !440
// CHECK:STDOUT:   %.loc45_21.4.v = getelementptr inbounds nuw i8, ptr %.loc45_21.3.temp, i64 0, !dbg !440
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc45_21.3.temp, ptr align 4 @D.val.loc45_21.7, i64 4, i1 false), !dbg !440
// CHECK:STDOUT:   %P.call.loc46_13 = call i32 @"_CP:overload0.Main.b8fe5a5bbba001de"(ptr @C.val.loc44_21.7), !dbg !444
// CHECK:STDOUT:   %Int.as.MulWith.impl.Op.call = mul i32 %P.call.loc46_13, 2, !dbg !444
// CHECK:STDOUT:   %P.call.loc46_24 = call i32 @"_CP:overload1.Main.931317eeae6ffe17"(ptr @D.val.loc45_21.7), !dbg !446
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %Int.as.MulWith.impl.Op.call, %P.call.loc46_24, !dbg !444
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.call = sub i32 %Int.as.AddWith.impl.Op.call, 40, !dbg !444
// CHECK:STDOUT:   ret i32 %Int.as.SubWith.impl.Op.call, !dbg !447
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CP:overload0.Main.b8fe5a5bbba001de"(ptr %x) #0 !dbg !448 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 10, !dbg !453
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CP:overload1.Main.931317eeae6ffe17"(ptr %x) #0 !dbg !455 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 20, !dbg !460
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!392}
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
// CHECK:STDOUT: !336 = !{!7, !7}
// CHECK:STDOUT: !337 = !DISubroutineType(types: !336)
// CHECK:STDOUT: !391 = !DIFile(filename: "overload_probe_require.carbon", directory: "")
// CHECK:STDOUT: !392 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !391, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !393 = distinct !DISubprogram(name: "K", linkageName: "_CK.C.Main:J.Main", scope: null, file: !391, line: 28, type: !9, spFlags: DISPFlagDefinition, unit: !392, retainedNodes: !400)
// CHECK:STDOUT: !394 = !DILocalVariable(arg: 1, scope: !393, type: !7)
// CHECK:STDOUT: !398 = !DILocation(line: 28, column: 32, scope: !393)
// CHECK:STDOUT: !399 = !DILocation(line: 28, column: 25, scope: !393)
// CHECK:STDOUT: !400 = !{!394}
// CHECK:STDOUT: !401 = distinct !DISubprogram(name: "Wrap", linkageName: "_CWrap.C.Main", scope: null, file: !391, line: 30, type: !337, spFlags: DISPFlagDefinition, unit: !392, retainedNodes: !409)
// CHECK:STDOUT: !402 = !DILocalVariable(arg: 1, scope: !401, type: !7)
// CHECK:STDOUT: !406 = !DILocation(line: 30, column: 42, scope: !401)
// CHECK:STDOUT: !407 = !DILocation(line: 30, column: 36, scope: !401)
// CHECK:STDOUT: !408 = !DILocation(line: 30, column: 29, scope: !401)
// CHECK:STDOUT: !409 = !{!402}
// CHECK:STDOUT: !410 = distinct !DISubprogram(name: "V", linkageName: "_CV.C.Main", scope: null, file: !391, line: 31, type: !9, spFlags: DISPFlagDefinition, unit: !392, retainedNodes: !417)
// CHECK:STDOUT: !411 = !DILocalVariable(arg: 1, scope: !410, type: !7)
// CHECK:STDOUT: !415 = !DILocation(line: 31, column: 30, scope: !410)
// CHECK:STDOUT: !416 = !DILocation(line: 31, column: 23, scope: !410)
// CHECK:STDOUT: !417 = !{!411}
// CHECK:STDOUT: !418 = distinct !DISubprogram(name: "Wrap", linkageName: "_CWrap.D.Main", scope: null, file: !391, line: 36, type: !9, spFlags: DISPFlagDefinition, unit: !392, retainedNodes: !425)
// CHECK:STDOUT: !419 = !DILocalVariable(arg: 1, scope: !418, type: !7)
// CHECK:STDOUT: !423 = !DILocation(line: 36, column: 33, scope: !418)
// CHECK:STDOUT: !424 = !DILocation(line: 36, column: 26, scope: !418)
// CHECK:STDOUT: !425 = !{!419}
// CHECK:STDOUT: !426 = distinct !DISubprogram(name: "V", linkageName: "_CV.D.Main", scope: null, file: !391, line: 37, type: !9, spFlags: DISPFlagDefinition, unit: !392, retainedNodes: !433)
// CHECK:STDOUT: !427 = !DILocalVariable(arg: 1, scope: !426, type: !7)
// CHECK:STDOUT: !431 = !DILocation(line: 37, column: 30, scope: !426)
// CHECK:STDOUT: !432 = !DILocation(line: 37, column: 23, scope: !426)
// CHECK:STDOUT: !433 = !{!427}
// CHECK:STDOUT: !434 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !391, line: 43, type: !11, spFlags: DISPFlagDefinition, unit: !392)
// CHECK:STDOUT: !437 = !DILocation(line: 44, column: 14, scope: !434)
// CHECK:STDOUT: !440 = !DILocation(line: 45, column: 14, scope: !434)
// CHECK:STDOUT: !444 = !DILocation(line: 46, column: 10, scope: !434)
// CHECK:STDOUT: !446 = !DILocation(line: 46, column: 21, scope: !434)
// CHECK:STDOUT: !447 = !DILocation(line: 46, column: 3, scope: !434)
// CHECK:STDOUT: !448 = distinct !DISubprogram(name: "P", linkageName: "_CP:overload0.Main.b8fe5a5bbba001de", scope: null, file: !391, line: 40, type: !9, spFlags: DISPFlagDefinition, unit: !392, retainedNodes: !454)
// CHECK:STDOUT: !449 = !DILocalVariable(arg: 1, scope: !448, type: !7)
// CHECK:STDOUT: !453 = !DILocation(line: 40, column: 58, scope: !448)
// CHECK:STDOUT: !454 = !{!449}
// CHECK:STDOUT: !455 = distinct !DISubprogram(name: "P", linkageName: "_CP:overload1.Main.931317eeae6ffe17", scope: null, file: !391, line: 41, type: !9, spFlags: DISPFlagDefinition, unit: !392, retainedNodes: !461)
// CHECK:STDOUT: !456 = !DILocalVariable(arg: 1, scope: !455, type: !7)
// CHECK:STDOUT: !460 = !DILocation(line: 41, column: 46, scope: !455)
// CHECK:STDOUT: !461 = !{!456}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'checked_caller.carbon'
// CHECK:STDOUT: source_filename = "checked_caller.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val = internal constant { i32 } { i32 7 }
// CHECK:STDOUT: @C.val.loc18_21.7 = internal constant { i32 } { i32 7 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CGet.C.Main(ptr %self) #0 !dbg !464 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_36.1.v = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !469
// CHECK:STDOUT:   %.loc14_36.2 = load i32, ptr %.loc14_36.1.v, align 4, !dbg !469
// CHECK:STDOUT:   ret i32 %.loc14_36.2, !dbg !470
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !472 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc18_21.3.temp = alloca { i32 }, align 4, !dbg !475
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc18_21.3.temp), !dbg !475
// CHECK:STDOUT:   %.loc18_21.4.v = getelementptr inbounds nuw i8, ptr %.loc18_21.3.temp, i64 0, !dbg !475
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc18_21.3.temp, ptr align 4 @C.val.loc18_21.7, i64 4, i1 false), !dbg !475
// CHECK:STDOUT:   %Caller.call = call i32 @_CCaller.Main.9522ff908e97e267(ptr @C.val.loc18_21.7), !dbg !479
// CHECK:STDOUT:   ret i32 %Caller.call, !dbg !480
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CCaller.Main.9522ff908e97e267(ptr %x) #0 !dbg !481 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %CallGet.call = call i32 @_CCallGet.Main.1053fbb623dd01c3(ptr %x), !dbg !487
// CHECK:STDOUT:   ret i32 %CallGet.call, !dbg !488
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CCallGet.Main.1053fbb623dd01c3(ptr %x) #0 !dbg !490 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %C.Get.call = call i32 @_CGet.C.Main(ptr %x), !dbg !495
// CHECK:STDOUT:   ret i32 %C.Get.call, !dbg !496
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!463}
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
// CHECK:STDOUT: !462 = !DIFile(filename: "checked_caller.carbon", directory: "")
// CHECK:STDOUT: !463 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !462, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !464 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.C.Main", scope: null, file: !462, line: 14, type: !9, spFlags: DISPFlagDefinition, unit: !463, retainedNodes: !471)
// CHECK:STDOUT: !465 = !DILocalVariable(arg: 1, scope: !464, type: !7)
// CHECK:STDOUT: !469 = !DILocation(line: 14, column: 32, scope: !464)
// CHECK:STDOUT: !470 = !DILocation(line: 14, column: 25, scope: !464)
// CHECK:STDOUT: !471 = !{!465}
// CHECK:STDOUT: !472 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !462, line: 17, type: !11, spFlags: DISPFlagDefinition, unit: !463)
// CHECK:STDOUT: !475 = !DILocation(line: 18, column: 14, scope: !472)
// CHECK:STDOUT: !479 = !DILocation(line: 19, column: 10, scope: !472)
// CHECK:STDOUT: !480 = !DILocation(line: 19, column: 3, scope: !472)
// CHECK:STDOUT: !481 = distinct !DISubprogram(name: "Caller", linkageName: "_CCaller.Main.9522ff908e97e267", scope: null, file: !462, line: 10, type: !9, spFlags: DISPFlagDefinition, unit: !463, retainedNodes: !489)
// CHECK:STDOUT: !482 = !DILocalVariable(arg: 1, scope: !481, type: !7)
// CHECK:STDOUT: !487 = !DILocation(line: 10, column: 42, scope: !481)
// CHECK:STDOUT: !488 = !DILocation(line: 10, column: 35, scope: !481)
// CHECK:STDOUT: !489 = !{!482}
// CHECK:STDOUT: !490 = distinct !DISubprogram(name: "CallGet", linkageName: "_CCallGet.Main.1053fbb623dd01c3", scope: null, file: !462, line: 8, type: !9, spFlags: DISPFlagDefinition, unit: !463, retainedNodes: !497)
// CHECK:STDOUT: !491 = !DILocalVariable(arg: 1, scope: !490, type: !7)
// CHECK:STDOUT: !495 = !DILocation(line: 8, column: 54, scope: !490)
// CHECK:STDOUT: !496 = !DILocation(line: 8, column: 47, scope: !490)
// CHECK:STDOUT: !497 = !{!491}
// CHECK:STDOUT:
