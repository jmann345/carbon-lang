// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=only
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/function/call/ref.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/function/call/ref.carbon

// --- basics.carbon

library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn F(ref x: i32);

fn G() {
  var y: i32 = 0;

  F(ref y);
}
//@dump-sem-ir-end

// --- class.carbon

library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
class C {
  fn F(ref self);
}

fn G() {
  var c: C;

  c.F();
}
//@dump-sem-ir-end

// --- fail_ref_not_durable_ref.carbon

library "[[@TEST_NAME]]";

fn F(ref x: i32);

fn G() {
  let y: i32 = 0;
  // CHECK:STDERR:        ╭─┤ fail_ref_not_durable_ref.carbon:[[@LINE+11]]:5
  // CHECK:STDERR:        │ fn F(ref x: i32);
  // CHECK:STDERR:        ·      ─────┬────
  // CHECK:STDERR:        ·           ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   F(ref y);
  // CHECK:STDERR:        ·     ━━┳━━
  // CHECK:STDERR:        ·       ┗━━┫ error: value expression passed to reference parameter
  // CHECK:STDERR:        ·          ┃        [ValueForRefParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  F(ref y);
}

// --- fail_missing_ref.carbon

library "[[@TEST_NAME]]";

fn F(ref x: i32);

fn G() {
  var y: i32 = 0;
  // CHECK:STDERR:        ╭─┤ fail_missing_ref.carbon:[[@LINE+11]]:5
  // CHECK:STDERR:        │ fn F(ref x: i32);
  // CHECK:STDERR:        ·      ─────┬────
  // CHECK:STDERR:        ·           ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   F(y);
  // CHECK:STDERR:        ·     ┳
  // CHECK:STDERR:        ·     ┗━━┫ error: argument to `ref` parameter not marked with `ref`
  // CHECK:STDERR:        ·        ┃        [RefParamNoRefTag]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  F(y);
}

// --- fail_unnecessary_ref.carbon

library "[[@TEST_NAME]]";

fn F(x: i32);

fn G() {
  var y: i32 = 0;

  // CHECK:STDERR:        ╭─┤ fail_unnecessary_ref.carbon:[[@LINE+8]]:27
  // CHECK:STDERR: ->     │   var unused z: (i32,) = (ref y,);
  // CHECK:STDERR:        ·                           ┳━━━━
  // CHECK:STDERR:        ·                           ┗━━┫ error: `ref` tag is not an argument to a `ref`
  // CHECK:STDERR:        ·                              ┃        parameter
  // CHECK:STDERR:        ·                              ┃        [RefTagNoRefParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused z: (i32,) = (ref y,);
  // CHECK:STDERR:        ╭─┤ fail_unnecessary_ref.carbon:[[@LINE+11]]:5
  // CHECK:STDERR:        │ fn F(x: i32);
  // CHECK:STDERR:        ·      ───┬──
  // CHECK:STDERR:        ·         ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   F(ref y);
  // CHECK:STDERR:        ·     ━━┳━━
  // CHECK:STDERR:        ·       ┗━━┫ error: `ref` tag is not an argument to a `ref` parameter
  // CHECK:STDERR:        ·          ┃        [RefTagNoRefParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  F(ref y);
}

// --- converted_ref_arg.carbon

library "[[@TEST_NAME]]";

base class C {}
class D { extend base: C; }

fn F(ref c: C);
fn G(ref d: D) { F(ref d); }

// --- converted_ref_arg_same_object.carbon

library "[[@TEST_NAME]]";

interface I {}

base class B {
  fn Set(ref self);
  var n: i32;
}
class D {
  extend base: B;
  impl as I {}
}

fn ToConst(ref n: const i32);
fn ToConstD(ref d: const D);
fn ToBase(ref b: B);
fn ToConstBase(ref b: const B);
fn ToClass(ref d: D);
fn ToFacet(ref d: D as I);
fn ToGeneric[T: I](ref x: T) { ToGeneric(ref x); }
fn MakeD() -> D;

fn G(ref d: D, ref facet: D as I, p: D*) {
  ToConst(ref d.n);
  ToConstD(ref d);
  ToBase(ref d);
  ToBase(ref *p);
  ToConstBase(ref d);
  ToClass(ref facet);
  ToFacet(ref d);
  ToGeneric(ref d);
  B.Set(ref d);
  d.Set();
  // The object that a method is called on can be a temporary.
  MakeD().Set();
}

class E {
  fn GetConst(ref self: const Self);
}
fn MakeE() -> E;

// A temporary that is not of the type of `self` yet gets its storage before it
// is converted.
fn ConvertTemporary[template T: type](unused t: T*) {
  MakeE().(E.GetConst)();
  MakeE().(T.GetConst)();
}

// A cast in a template refers to the same object if it does in the specific.
fn CastInTemplate[template T: type](ref x: T) -> ref B {
  ToBase(ref (x as D));
  return x as D;
}

fn UseTemplates(ref d: D, e: E*) {
  ConvertTemporary(e);
  let unused ref b: B = CastInTemplate(ref d);
}

// --- fail_converted_ref_arg_new_object.carbon

library "[[@TEST_NAME]]";

class Real {
  fn Set(ref self);
  var n: i32;
}
class Other {
  impl as Core.ImplicitAs(Real) {
    fn Convert(self) -> Real;
  }
}
class Unrelated {}
fn MakeOther() -> Other;

fn F(ref x: Real);
fn InTuple((ref x: Real, y: i32));
class Generic(T: type) {
  fn F(unused ref x: T) {}
}
fn FromGeneric[T: Core.ImplicitAs(Real)](ref x: T) {
  // CHECK:STDERR:        ╭─┤ fail_converted_ref_arg_new_object.carbon:[[@LINE+11]]:5
  // CHECK:STDERR:        │ fn F(ref x: Real);
  // CHECK:STDERR:        ·      ─────┬─────
  // CHECK:STDERR:        ·           ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   F(ref x);
  // CHECK:STDERR:        ·     ━━┳━━
  // CHECK:STDERR:        ·       ┗━━┫ error: cannot bind reference of type `Real` to expression of type `T`
  // CHECK:STDERR:        ·          ┃        [ConversionFailureRefBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  F(ref x);
}

fn UserDefined(ref other: Other, ref unrelated: Unrelated) {
  // CHECK:STDERR:        ╭─┤ fail_converted_ref_arg_new_object.carbon:[[@LINE+12]]:5
  // CHECK:STDERR:        │ fn F(ref x: Real);
  // CHECK:STDERR:        ·      ─────┬─────
  // CHECK:STDERR:        ·           ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   F(ref other);
  // CHECK:STDERR:        ·     ┳━━━━━━━━
  // CHECK:STDERR:        ·     ┗━━┫ error: cannot bind reference of type `Real` to expression of type
  // CHECK:STDERR:        ·        ┃        `Other`
  // CHECK:STDERR:        ·        ┃        [ConversionFailureRefBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  F(ref other);
  // CHECK:STDERR:        ╭─┤ fail_converted_ref_arg_new_object.carbon:[[@LINE+12]]:19
  // CHECK:STDERR:        │   fn F(unused ref x: T) {}
  // CHECK:STDERR:        ·               ────┬───
  // CHECK:STDERR:        ·                   ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Generic(Real).F(ref other);
  // CHECK:STDERR:        ·                   ┳━━━━━━━━
  // CHECK:STDERR:        ·                   ┗━━┫ error: cannot bind reference of type `Real` to expression
  // CHECK:STDERR:        ·                      ┃        of type `Other`
  // CHECK:STDERR:        ·                      ┃        [ConversionFailureRefBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Generic(Real).F(ref other);
  // CHECK:STDERR:        ╭─┤ fail_converted_ref_arg_new_object.carbon:[[@LINE+13]]:12
  // CHECK:STDERR:        │ fn InTuple((ref x: Real, y: i32));
  // CHECK:STDERR:        ·            ──────────┬──────────
  // CHECK:STDERR:        ·                      ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                         │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   InTuple((ref other, 1));
  // CHECK:STDERR:        ·            ┳━━━━━━━━
  // CHECK:STDERR:        ·            ┗━━┫ error: cannot bind reference of type `Real` to expression of
  // CHECK:STDERR:        ·               ┃        type `Other`
  // CHECK:STDERR:        ·               ┃        [ConversionFailureRefBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  InTuple((ref other, 1));
  // CHECK:STDERR:        ╭─┤ fail_converted_ref_arg_new_object.carbon:[[@LINE+11]]:3
  // CHECK:STDERR:        │   fn Set(ref self);
  // CHECK:STDERR:        ·          ────┬───
  // CHECK:STDERR:        ·              ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   other.(Real.Set)();
  // CHECK:STDERR:        ·   ┳━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot bind reference of type `Real` to expression of type `Other`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureRefBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  other.(Real.Set)();
  // CHECK:STDERR:        ╭─┤ fail_converted_ref_arg_new_object.carbon:[[@LINE+11]]:3
  // CHECK:STDERR:        │   fn Set(ref self);
  // CHECK:STDERR:        ·          ────┬───
  // CHECK:STDERR:        ·              ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   MakeOther().(Real.Set)();
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot bind reference of type `Real` to expression of type `Other`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureRefBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  MakeOther().(Real.Set)();
  // CHECK:STDERR:        ╭─┤ fail_converted_ref_arg_new_object.carbon:[[@LINE+12]]:12
  // CHECK:STDERR:        │   fn Set(ref self);
  // CHECK:STDERR:        ·          ────┬───
  // CHECK:STDERR:        ·              ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Real.Set(ref other);
  // CHECK:STDERR:        ·            ┳━━━━━━━━
  // CHECK:STDERR:        ·            ┗━━┫ error: cannot bind reference of type `Real` to expression of
  // CHECK:STDERR:        ·               ┃        type `Other`
  // CHECK:STDERR:        ·               ┃        [ConversionFailureRefBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Real.Set(ref other);
  // CHECK:STDERR:        ╭─┤ fail_converted_ref_arg_new_object.carbon:[[@LINE+12]]:5
  // CHECK:STDERR:        │ fn F(ref x: Real);
  // CHECK:STDERR:        ·      ─────┬─────
  // CHECK:STDERR:        ·           ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   F(ref unrelated);
  // CHECK:STDERR:        ·     ┳━━━━━━━━━━━━
  // CHECK:STDERR:        ·     ┗━━┫ error: cannot implicitly convert expression of type `Unrelated` to
  // CHECK:STDERR:        ·        ┃        `Real`
  // CHECK:STDERR:        ·        ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  F(ref unrelated);
}

fn Builtin(ref s: {.n: i32}) {
  // CHECK:STDERR:        ╭─┤ fail_converted_ref_arg_new_object.carbon:[[@LINE+12]]:5
  // CHECK:STDERR:        │ fn F(ref x: Real);
  // CHECK:STDERR:        ·      ─────┬─────
  // CHECK:STDERR:        ·           ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   F(ref s);
  // CHECK:STDERR:        ·     ┳━━━━
  // CHECK:STDERR:        ·     ┗━━┫ error: cannot bind reference of type `Real` to expression of type
  // CHECK:STDERR:        ·        ┃        `{.n: i32}`
  // CHECK:STDERR:        ·        ┃        [ConversionFailureRefBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  F(ref s);
}

fn RemoveConst(ref n: i32);
base class B {}
class D { extend base: B; }
fn PointerToBase(ref p: B*);

fn Qualifiers(ref n: const i32, ref d: D*) {
  // CHECK:STDERR:        ╭─┤ fail_converted_ref_arg_new_object.carbon:[[@LINE+12]]:15
  // CHECK:STDERR:        │ fn RemoveConst(ref n: i32);
  // CHECK:STDERR:        ·                ─────┬────
  // CHECK:STDERR:        ·                     ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   RemoveConst(ref n);
  // CHECK:STDERR:        ·               ┳━━━━
  // CHECK:STDERR:        ·               ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·                  ┃        `const i32` to `i32`
  // CHECK:STDERR:        ·                  ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  RemoveConst(ref n);
  // CHECK:STDERR:        ╭─┤ fail_converted_ref_arg_new_object.carbon:[[@LINE+13]]:17
  // CHECK:STDERR:        │ fn PointerToBase(ref p: B*);
  // CHECK:STDERR:        ·                  ────┬────
  // CHECK:STDERR:        ·                      ╰──┤ initializing function parameter
  // CHECK:STDERR:        ·                         │ [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   PointerToBase(ref d);
  // CHECK:STDERR:        ·                 ┳━━━━
  // CHECK:STDERR:        ·                 ┗━━┫ error: cannot bind reference of type `B*` to expression of
  // CHECK:STDERR:        ·                    ┃        type `D*`
  // CHECK:STDERR:        ·                    ┃        [ConversionFailureRefBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  PointerToBase(ref d);
}

// --- fail_converted_ref_arg_in_template.carbon

library "[[@TEST_NAME]]";

base class B {}
class D { extend base: B; }
class Other {
  impl as Core.ImplicitAs(B) {
    fn Convert(self) -> B;
  }
}

fn F(ref x: B);
fn Template[template T: type](ref x: T) {
  // CHECK:STDERR:        ╭─┤ fail_converted_ref_arg_in_template.carbon:[[@LINE+15]]:5
  // CHECK:STDERR:        │ fn F(ref x: B);
  // CHECK:STDERR:        ·      ────┬───
  // CHECK:STDERR:        ·          ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   F(ref x);
  // CHECK:STDERR:        ·     ━┳━━━
  // CHECK:STDERR:        ·      ┗━━┫ error: cannot bind reference of type `B` to expression of type `Other`
  // CHECK:STDERR:        ·         ┃        [ConversionFailureRefBinding]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   Template(ref other);
  // CHECK:STDERR:        ·   ────┬───
  // CHECK:STDERR:        ·       ╰──┤ in monomorphization of `Template(Other)` here [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  F(ref x);
}
class Cast {
  impl as Core.As(B) {
    fn Convert(self) -> B;
  }
}
fn CastTemplate[template T: type](ref x: T) {
  // CHECK:STDERR:        ╭─┤ fail_converted_ref_arg_in_template.carbon:[[@LINE+12]]:5
  // CHECK:STDERR: ->     │   F(ref (x as B));
  // CHECK:STDERR:        ·     ━━━━━━┳━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: value expression passed to reference parameter
  // CHECK:STDERR:        ·              ┃        [ValueForRefParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   CastTemplate(ref cast);
  // CHECK:STDERR:        ·   ──────┬─────
  // CHECK:STDERR:        ·         ╰──┤ in monomorphization of `CastTemplate(Cast)` here
  // CHECK:STDERR:        ·            │ [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  F(ref (x as B));
}

fn G(ref b: B, ref d: D, ref other: Other, ref cast: Cast) {
  Template(ref b);
  Template(ref d);
  Template(ref other);
  CastTemplate(ref d);
  CastTemplate(ref cast);
}

// --- fail_temporary_ref_arg.carbon

library "[[@TEST_NAME]]";

class C {
  fn Set(ref self);
  var n: i32;
}

fn F(ref n: i32);
fn MakeInt() -> i32;
fn MakeC() -> C;

fn G() {
  // CHECK:STDERR:        ╭─┤ fail_temporary_ref_arg.carbon:[[@LINE+11]]:5
  // CHECK:STDERR:        │ fn F(ref n: i32);
  // CHECK:STDERR:        ·      ─────┬────
  // CHECK:STDERR:        ·           ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   F(ref MakeInt());
  // CHECK:STDERR:        ·     ━━━━━━┳━━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: value expression passed to reference parameter
  // CHECK:STDERR:        ·              ┃        [ValueForRefParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  F(ref MakeInt());
  // CHECK:STDERR:        ╭─┤ fail_temporary_ref_arg.carbon:[[@LINE+11]]:5
  // CHECK:STDERR:        │ fn F(ref n: i32);
  // CHECK:STDERR:        ·      ─────┬────
  // CHECK:STDERR:        ·           ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   F(ref MakeC().n);
  // CHECK:STDERR:        ·     ━━━━━━┳━━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: value expression passed to reference parameter
  // CHECK:STDERR:        ·              ┃        [ValueForRefParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  F(ref MakeC().n);
  // CHECK:STDERR:        ╭─┤ fail_temporary_ref_arg.carbon:[[@LINE+11]]:9
  // CHECK:STDERR:        │   fn Set(ref self);
  // CHECK:STDERR:        ·          ────┬───
  // CHECK:STDERR:        ·              ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   C.Set(ref MakeC());
  // CHECK:STDERR:        ·         ━━━━━┳━━━━━
  // CHECK:STDERR:        ·              ┗━━┫ error: value expression passed to reference parameter
  // CHECK:STDERR:        ·                 ┃        [ValueForRefParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  C.Set(ref MakeC());
}

// CHECK:STDOUT: --- basics.carbon = $basics
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %x.param_patt: %pattern_type.d94 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %y.patt: %pattern_type.d94 = ref_binding_pattern y [concrete]
// CHECK:STDOUT:   %y.var_patt: %pattern_type.d94 = var_pattern %y.patt [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %x.param_patt: %pattern_type.d94 = ref_param_pattern [concrete = constants.%x.param_patt]
// CHECK:STDOUT:     %x.patt: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt [concrete = constants.%x.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %x.param: ref %i32 = ref_param call_param0
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %x: ref %i32 = wrapper_binding x, %x.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %G.decl: %G.type = fn_decl @G [concrete = constants.%G] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%x.param: ref %i32);
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %y.var: ref %i32 = var_storage %y.var_patt
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc8_3.1: <bound method> = bound_method %int_0, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc8_3.2: <bound method> = bound_method %int_0, %specific_fn [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc8_3.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc8: init %i32 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.753]
// CHECK:STDOUT:   assign %y.var, %.loc8
// CHECK:STDOUT:   %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %y: ref %i32 = wrapper_binding y, %y.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %y.patt: %pattern_type.d94 = ref_binding_pattern y [concrete = constants.%y.patt]
// CHECK:STDOUT:     %y.var_patt: %pattern_type.d94 = var_pattern %y.patt [concrete = constants.%y.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %F.ref: %F.type = name_ref F, file.%F.decl [concrete = constants.%F]
// CHECK:STDOUT:   %y.ref: ref %i32 = name_ref y, %y
// CHECK:STDOUT:   %.loc10: %i32 = ref_tag %y.ref
// CHECK:STDOUT:   %F.call: init %empty_tuple.type = call %F.ref(%y.ref)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc8_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc8_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- class.carbon = $class
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %pattern_type.98b: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %self.param_patt.99a: %pattern_type.98b = ref_param_pattern [concrete]
// CHECK:STDOUT:   %self.patt.cbd: %pattern_type.98b = wrapper_binding_pattern self, %self.param_patt.99a [concrete]
// CHECK:STDOUT:   %C.F.type: type = fn_type @C.F [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %C.F: %C.F.type = struct_value () [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %c.patt: %pattern_type.98b = ref_binding_pattern c [concrete]
// CHECK:STDOUT:   %c.var_patt: %pattern_type.98b = var_pattern %c.patt [concrete]
// CHECK:STDOUT:   %DefaultOrUnformed.type: type = facet_type <@DefaultOrUnformed> [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as.DefaultOrUnformed.impl.Op.type.dc0: type = fn_type @T.as.DefaultOrUnformed.impl.Op, @T.as.DefaultOrUnformed.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %T.as.DefaultOrUnformed.impl.Op.98f: %T.as.DefaultOrUnformed.impl.Op.type.dc0 = struct_value () [symbolic]
// CHECK:STDOUT:   %DefaultOrUnformed.impl_witness.58e: <witness> = impl_witness imports.%DefaultOrUnformed.impl_witness_table.dff, @T.as.DefaultOrUnformed.impl(%C) [concrete]
// CHECK:STDOUT:   %DefaultOrUnformed.facet: %DefaultOrUnformed.type = facet_value %C, (%DefaultOrUnformed.impl_witness.58e) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.66f: @T.as.DefaultOrUnformed.impl.%T.as.DefaultOrUnformed.impl.Op.type (%T.as.DefaultOrUnformed.impl.Op.type.dc0) = import_ref Core//prelude/parts/default, loc{{\d+_\d+}}, loaded [symbolic = @T.as.DefaultOrUnformed.impl.%T.as.DefaultOrUnformed.impl.Op (constants.%T.as.DefaultOrUnformed.impl.Op.98f)]
// CHECK:STDOUT:   %DefaultOrUnformed.impl_witness_table.dff = impl_witness_table (%Core.import_ref.66f), @T.as.DefaultOrUnformed.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %C.decl: type = class_decl @C [concrete = constants.%C] {} {}
// CHECK:STDOUT:   %G.decl: %G.type = fn_decl @G [concrete = constants.%G] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @C {
// CHECK:STDOUT:   %C.F.decl: %C.F.type = fn_decl @C.F [concrete = constants.%C.F] {
// CHECK:STDOUT:     %self.param_patt: %pattern_type.98b = ref_param_pattern [concrete = constants.%self.param_patt.99a]
// CHECK:STDOUT:     %self.patt: %pattern_type.98b = wrapper_binding_pattern self, %self.param_patt [concrete = constants.%self.patt.cbd]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %self.param: ref %C = ref_param call_param0
// CHECK:STDOUT:     %Self.ref: type = name_ref Self, constants.%C [concrete = constants.%C]
// CHECK:STDOUT:     %self: ref %C = wrapper_binding self, %self.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%C
// CHECK:STDOUT:   .F = %C.F.decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @C.F(%self.param: ref %C);
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.var: ref %C = var_storage %c.var_patt
// CHECK:STDOUT:   %DefaultOrUnformed.facet: %DefaultOrUnformed.type = facet_value constants.%C, (constants.%DefaultOrUnformed.impl_witness.58e) [concrete = constants.%DefaultOrUnformed.facet]
// CHECK:STDOUT:   %.loc10_11.1: %DefaultOrUnformed.type = converted constants.%C, %DefaultOrUnformed.facet [concrete = constants.%DefaultOrUnformed.facet]
// CHECK:STDOUT:   %as_type: type = facet_access_type %.loc10_11.1 [concrete = constants.%C]
// CHECK:STDOUT:   %.loc10_11.2: type = converted %.loc10_11.1, %as_type [concrete = constants.%C]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc10_3: ref %C = splice_block %c.var {}
// CHECK:STDOUT:   %T.as.DefaultOrUnformed.impl.Op.call: init %C to %.loc10_3 = call %T.as.DefaultOrUnformed.impl.Op.specific_fn()
// CHECK:STDOUT:   assign %c.var, %T.as.DefaultOrUnformed.impl.Op.call
// CHECK:STDOUT:   %C.ref: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:   %c: ref %C = wrapper_binding c, %c.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %c.patt: %pattern_type.98b = ref_binding_pattern c [concrete = constants.%c.patt]
// CHECK:STDOUT:     %c.var_patt: %pattern_type.98b = var_pattern %c.patt [concrete = constants.%c.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %c.ref: ref %C = name_ref c, %c
// CHECK:STDOUT:   %F.ref: %C.F.type = name_ref F, @C.%C.F.decl [concrete = constants.%C.F]
// CHECK:STDOUT:   %C.F.bound: <bound method> = bound_method %c.ref, %F.ref
// CHECK:STDOUT:   %C.F.call: init %empty_tuple.type = call %C.F.bound(%c.ref)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10(%self.param: ref %C) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc10(%self.param: ref %C) = "no_op";
// CHECK:STDOUT:
