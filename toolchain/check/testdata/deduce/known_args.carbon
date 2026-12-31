// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/convert.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/deduce/known_args.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/deduce/known_args.carbon

// A parameter type can refer to a generic parameter whose argument is known
// before deduction, because it belongs to the enclosing specific or because the
// call gives it explicitly. The argument for such a parameter is converted to
// the resulting type; its own type doesn't need to satisfy the constraint on
// the generic parameter. In these tests, `Source` implicitly converts to
// `Target`, and only `Target` implements `Z`.

// --- types.carbon

library "[[@TEST_NAME]]";

interface Z {}

class Target {
  impl as Z {}
  var n: ();
}

class Source {
  impl as Core.ImplicitAs(Target) {
    fn Convert(self) -> Target;
  }
}

class C(T: Z) {
  fn F(unused x: T) {}
}

// --- class_param.carbon

library "[[@TEST_NAME]]";

import library "types";

// The only conversion is the one that initializes `x`.
fn Call(s: Source) {
  //@dump-sem-ir-begin
  C(Target).F(s);
  //@dump-sem-ir-end
}

fn CallWithStructLiteral() {
  C(Target).F({.n = ()});
}

// The known argument can depend on a parameter of the caller.
fn CallSymbolic(generic U: Z & Core.Destroy where Source impls Core.ImplicitAs(.Self),
                s: Source) {
  C(U).F(s);
}

// --- known_within_type.carbon

library "[[@TEST_NAME]]";

import library "types";

class D(T: Z) {
  fn InTuple(unused x: (T, T)) {}
  fn InStruct(unused x: {.a: T}) {}
  fn AsVar(unused var x: T) {}
  class Inner(U: Z) {
    fn F(unused x: T, unused y: U) {}
  }
}

fn Call(s: Source, t: Target) {
  D(Target).InTuple((s, t));
  D(Target).InStruct({.a = s});
  D(Target).AsVar(s);
  D(Target).Inner(Target).F(s, s);
}

// --- known_and_deduced.carbon

library "[[@TEST_NAME]]";

import library "types";

class Other {
  impl as Z {}
}

class D(T: Z) {
  fn F[U: Z](unused self, unused x: T, unused y: U) {}
  fn G[U: Z](unused x: (T, U)) {}
}

fn Call(d: D(Target), s: Source, o: Other) {
  d.F(s, o);
  D(Target).G((s, o));
}

// --- explicit_param.carbon

library "[[@TEST_NAME]]";

import library "types";

fn F(generic T: Z, unused x: T) {}
fn G(generic T: Z, unused x: (T, T)) {}

fn Call(s: Source, t: Target) {
  F(Target, s);
  G(Target, (t, s));
}

// --- generic_param_of_known_type.carbon

library "[[@TEST_NAME]]";

import library "types";

class D(T: Z) {
  fn F(unused generic X: T) {}
}

fn Call() {
  D(Target).F({.n = ()});
}

// --- interface_param.carbon

library "[[@TEST_NAME]]";

import library "types";

interface I(T: Z) {
  fn F(self, x: T);
}

fn Call[U: I(Target)](u: U, s: Source) {
  u.F(s);
}

// --- associated_constant.carbon

library "[[@TEST_NAME]]";

import library "types";

interface HasTarget {
  let T: Z;
  fn F(self, x: T);
}

class A {
  impl as HasTarget where .T = Target {
    fn F(unused self, unused x: Target) {}
  }
}

class D(U: HasTarget) {
  fn F(unused x: U.T) {}
}

// `x` has a known type once `U` is deduced from `u`. No argument for `U` is
// deduced from `x`.
fn G[U: HasTarget](unused u: U, unused x: U.T) {}

fn Call[U: HasTarget where .T = Target](u: U, s: Source) {
  u.F(s);
  D(A).F(s);
  G({} as A, s);
}

// --- overload_set.carbon

library "[[@TEST_NAME]]";

import library "types";

class Other {}

class D(T: Z) {
  overload fn F(unused x: T) -> () { return (); }
  overload fn F(unused x: Other) -> {} { return {}; }
}

fn Call(s: Source, o: Other) {
  let unused a: () = D(Target).F(s);
  let unused b: {} = D(Target).F(o);
}

// --- overload_set_first_match.carbon

library "[[@TEST_NAME]]";

import library "types";

// The first member that accepts the argument is called, although a later one
// accepts it too, and without a conversion.
base class Base {
  impl as Z {}
}
class Derived {
  extend base: Base;
}

class D(T: Z) {
  overload fn Exact(unused x: T) -> () { return (); }
  overload fn Exact(unused x: Source) -> {} { return {}; }
  overload fn Generic(unused x: T) -> () { return (); }
  overload fn Generic[U: type](unused x: U) -> {} { return {}; }
  overload fn Pointer(unused x: T*) -> () { return (); }
  overload fn Pointer[U: type](unused x: U*) -> {} { return {}; }
}

fn Call(s: Source, p: Derived*, q: Source*) {
  let unused exact: () = D(Target).Exact(s);
  let unused generic_match: () = D(Target).Generic(s);
  let unused pointer: () = D(Base).Pointer(p);
  let unused other: {} = D(Base).Pointer(q);
}

// --- pack_of_known_type.carbon

library "[[@TEST_NAME]]";

import library "types";

class Packs(T: Z) {
  fn All(... unused each x: T) {}
  fn Mixed[... each U: type](unused first: T, ... unused each x: each U,
                             unused last: T) {}
}

fn Call(s: Source, t: Target) {
  Packs(Target).All(s, t, s);
  Packs(Target).Mixed(s, s, t, s);
}

// --- fail_no_conversion.carbon

library "[[@TEST_NAME]]";

import library "types";

class Other {}

fn Call(o: Other) {
  // CHECK:STDERR:        ╭─┤ fail_no_conversion.carbon:[[@LINE+13]]:15
  // CHECK:STDERR: ->     │   C(Target).F(o);
  // CHECK:STDERR:        ·               ┳
  // CHECK:STDERR:        ·               ┗━━┫ error: cannot implicitly convert expression of type `Other`
  // CHECK:STDERR:        ·                  ┃        to `Target`
  // CHECK:STDERR:        ·                  ┃        [ConversionFailure]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ types.carbon
  // CHECK:STDERR:        │   fn F(unused x: T) {}
  // CHECK:STDERR:        ·               ──┬─
  // CHECK:STDERR:        ·                 ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  C(Target).F(o);
}

// --- fail_constraint_not_satisfied.carbon

library "[[@TEST_NAME]]";

import library "types";

fn Call(s: Source) {
  // CHECK:STDERR:        ╭─┤ fail_constraint_not_satisfied.carbon:[[@LINE+13]]:3
  // CHECK:STDERR: ->     │   C(Source).F(s);
  // CHECK:STDERR:        ·   ━━━━┳━━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: cannot convert type `Source` into type implementing `Z`
  // CHECK:STDERR:        ·          ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ types.carbon
  // CHECK:STDERR:        │ class C(T: Z) {
  // CHECK:STDERR:        ·         ──┬─
  // CHECK:STDERR:        ·           ╰──┤ initializing generic parameter `T` declared here
  // CHECK:STDERR:        ·              │ [InitializingGenericParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  C(Source).F(s);
}

// --- fail_deduced_twice.carbon

library "[[@TEST_NAME]]";

import library "types";

fn F[T: Z](unused x: T, unused y: T) {}

// The type of each argument determines `T`, so the second one isn't converted
// to the type of the first.
fn Call(s: Source, t: Target) {
  // CHECK:STDERR:        ╭─┤ fail_deduced_twice.carbon:[[@LINE+12]]:3
  // CHECK:STDERR:        │ fn F[T: Z](unused x: T, unused y: T) {}
  // CHECK:STDERR:        ·    ┬
  // CHECK:STDERR:        ·    ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·       │ [DeductionGenericHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   F(t, s);
  // CHECK:STDERR:        ·   ━━━┳━━━
  // CHECK:STDERR:        ·      ┗━━┫ error: cannot convert type `Source` into type implementing `Z`
  // CHECK:STDERR:        ·         ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  F(t, s);
}

// CHECK:STDOUT: --- class_param.carbon = $class_param
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Source: type = class_type @Source [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %C.type: type = parameterized_class_name_type @C [concrete]
// CHECK:STDOUT:   %C.generic: %C.type = struct_value () [concrete]
// CHECK:STDOUT:   %Z.type: type = facet_type <@Z> [concrete]
// CHECK:STDOUT:   %T.100: %Z.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %C.F.type.45c: type = fn_type @C.F, @C(%T.100) [symbolic]
// CHECK:STDOUT:   %C.F.fb8: %C.F.type.45c = struct_value () [symbolic]
// CHECK:STDOUT:   %Target: type = class_type @Target [concrete]
// CHECK:STDOUT:   %Z.impl_witness: <witness> = impl_witness imports.%Z.impl_witness_table [concrete]
// CHECK:STDOUT:   %Z.facet.e58: %Z.type = facet_value %Target, (%Z.impl_witness) [concrete]
// CHECK:STDOUT:   %C.f56: type = class_type @C, @C(%Z.facet.e58) [concrete]
// CHECK:STDOUT:   %C.F.type.df3: type = fn_type @C.F, @C(%Z.facet.e58) [concrete]
// CHECK:STDOUT:   %C.F.807: %C.F.type.df3 = struct_value () [concrete]
// CHECK:STDOUT:   %C.F.specific_fn.0a4: <specific function> = specific_function %C.F.807, @C.F(%Z.facet.e58) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c55: type = facet_type <@ImplicitAs, @ImplicitAs(%Target)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.f93: %ImplicitAs.type.c55 = facet_value %Source, (%ImplicitAs.impl_witness) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.1f5: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Target, %ImplicitAs.facet.f93) [concrete]
// CHECK:STDOUT:   %.af8: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.1f5, %ImplicitAs.facet.f93 [concrete]
// CHECK:STDOUT:   %Source.as.ImplicitAs.impl.Convert.type: type = fn_type @Source.as.ImplicitAs.impl.Convert [concrete]
// CHECK:STDOUT:   %Source.as.ImplicitAs.impl.Convert: %Source.as.ImplicitAs.impl.Convert.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.Target: type = import_ref Main//types, Target, loaded [concrete = constants.%Target]
// CHECK:STDOUT:   %Main.C: %C.type = import_ref Main//types, C, loaded [concrete = constants.%C.generic]
// CHECK:STDOUT:   %Main.import_ref.c7c: @C.%C.F.type (%C.F.type.45c) = import_ref Main//types, loc18_21, loaded [symbolic = @C.%C.F (constants.%C.F.fb8)]
// CHECK:STDOUT:   %Z.impl_witness_table = impl_witness_table (), @Target.as.Z.impl [concrete]
// CHECK:STDOUT:   %Main.import_ref.af7e: %Source.as.ImplicitAs.impl.Convert.type = import_ref Main//types, loc13_31, loaded [concrete = constants.%Source.as.ImplicitAs.impl.Convert]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table = impl_witness_table (%Main.import_ref.af7e), @Source.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%s.param: %Source) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %C.ref: %C.type = name_ref C, imports.%Main.C [concrete = constants.%C.generic]
// CHECK:STDOUT:   %Target.ref: type = name_ref Target, imports.%Main.Target [concrete = constants.%Target]
// CHECK:STDOUT:   %Z.facet: %Z.type = facet_value %Target.ref, (constants.%Z.impl_witness) [concrete = constants.%Z.facet.e58]
// CHECK:STDOUT:   %.loc9_11: %Z.type = converted %Target.ref, %Z.facet [concrete = constants.%Z.facet.e58]
// CHECK:STDOUT:   %C: type = class_type @C, @C(constants.%Z.facet.e58) [concrete = constants.%C.f56]
// CHECK:STDOUT:   %.loc9_12: %C.F.type.df3 = specific_constant imports.%Main.import_ref.c7c, @C(constants.%Z.facet.e58) [concrete = constants.%C.F.807]
// CHECK:STDOUT:   %F.ref: %C.F.type.df3 = name_ref F, %.loc9_12 [concrete = constants.%C.F.807]
// CHECK:STDOUT:   %s.ref: %Source = name_ref s, %s
// CHECK:STDOUT:   %C.F.specific_fn: <specific function> = specific_function %F.ref, @C.F(constants.%Z.facet.e58) [concrete = constants.%C.F.specific_fn.0a4]
// CHECK:STDOUT:   %impl.elem0: %.af8 = impl_witness_access constants.%ImplicitAs.impl_witness, element0 [concrete = constants.%Source.as.ImplicitAs.impl.Convert]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %s.ref, %impl.elem0
// CHECK:STDOUT:   %.loc9_15.1: ref %Target = temporary_storage
// CHECK:STDOUT:   %Source.as.ImplicitAs.impl.Convert.call: init %Target to %.loc9_15.1 = call %bound_method(%s.ref)
// CHECK:STDOUT:   %.loc9_15.2: init %Target = converted %s.ref, %Source.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   %.loc9_15.3: ref %Target = temporary %.loc9_15.1, %.loc9_15.2
// CHECK:STDOUT:   %.loc9_15.4: %Target = acquire_value %.loc9_15.3
// CHECK:STDOUT:   %C.F.call: init %empty_tuple.type = call %C.F.specific_fn(%.loc9_15.4)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_15.1(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc9_15.1(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_15.2(%self.param: ref %Target) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DestroyImpl.WithSelf.Op.loc9_15.2(%self.param: ref %Target) = "no_op";
// CHECK:STDOUT:
