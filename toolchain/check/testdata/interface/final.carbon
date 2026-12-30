// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/convert.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interface/final.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interface/final.carbon

// --- require_specific_impl_definition.carbon
//@include-in-dumps
library "[[@TEST_NAME]]";

interface I { fn F(); }
interface J {}

final impl forall [T: J] T as I { fn F() {} }

// This is creating an indirection where the `final impl` requires an indirect
// instantiation when the caller forms the specific `UseI(C)`.
fn UseI(generic T: I) { T.F(); }
fn UseJ(generic T: J) { UseI(T); }

class C {}
impl C as J {}
fn Use() { UseJ(C); }

// --- require_specific_impl_definition_from_symbolic_impl_in_class_definition.carbon
//@include-in-dumps
library "[[@TEST_NAME]]";

interface I { fn F(); }
interface J {}

final impl forall [T: J] T as I { fn F() {} }

class B(U: I) {
  alias B1 = U;
}

class C(V: J) {
  // Does `V as I` which finds a symbolic ImplWitness. This adds a dependency
  // edge on the `T as I` impl's specific definition with a specific arg of `V`.
  alias C1 = B(V).B1;
}

class D {}
impl D as J {}
fn Use() {
  // Forms `C(D)` specific which also makes the ImplWitness concrete We now
  // have a dependency on the `T as I` impl with a specific arg of `D`. Forming
  // this specific must resolve the specific definition of the `T as I` impl
  // before we try to access `F` in it.
  alias C1 = C(D).C1;
  // Access `F` from the `T as I` impl with a specific arg of `D`. Compound member
  // access avoids performing a fresh lookup which would give an extra chance for
  // the specific definition to be resolved.
  C1.(I.F)();
}

// --- require_specific_impl_definition_from_lookup_impl_witness_in_class_definition.carbon
//@include-in-dumps
library "[[@TEST_NAME]]";

interface I { fn F(); }
interface J {}

final impl forall [T: J] T as I { fn F() {} }

class C(U: I) {
  // This puts a LookupImplWitness for `U as I` in the eval block of C.
  alias C1 = U.F;
}

fn UseI(generic T: I) { C(T).C1(); }
fn UseJ(generic T: J) { UseI(T); }

class D {}
impl D as J {}
fn Use() {
  UseJ(D);
}

// --- require_specific_impl_definition_through_specific_instantiation.carbon
//@include-in-dumps
library "[[@TEST_NAME]]";

interface L { let L1: type; }
interface M {}
final impl forall [T: M] T as L where .L1 = () {}

interface Y { let Y1: L; }
class C(U: Y) {
  // This puts a LookupImplWitness for `U.Y1 as L` in the eval block of C.
  alias C1 = U.Y1.L1;
}

fn F(generic T: Y where .Y1 impls M) {
  // Forms a specific of C whose definition must be resolved in order to
  // perform member access to C1. The resolved specific evaluates a modified
  // LookupImplWitness (`U` substed with `T`) and finds a `final impl` for L.
  //
  // A dependency on a specific impl is a dependency on the specific impl's
  // definition. We used to create a new instruction at the time we found the
  // `final impl` to encode that dependency. But that instruction would end up
  // in the eval block of `F` which is incorrect. The dependency needs to resolve
  // the impl's specific definition again when a specific is applied to `C` and
  // `U` is replaced.
  C(T).C1;
}

// --- require_specific_impl_definition_from_inside_impl_definition.carbon
//@include-in-dumps
library "[[@TEST_NAME]]";

interface I;

class B(U: I) {
  alias B1 = U;
}

interface J {}
// Allow the decl of `B(V)` where `V impls J`.
final impl forall [T: J] T as I;

interface I {
  fn F();
  fn G(generic V: J) -> B(V);
}

final impl forall [T: J] T as I {
  fn F() {}
  // The return type `B(V)` forms an ImplWitness of `V as I` which refers to
  // the impl currently being defined. This introduces a dependency from the
  // declaration of G to the specific `T as I` ImplDecl definition with a
  // symbolic argument of `V`.
  fn G(generic V: J) -> B(V) {
    return {};
  }
}

// Used to call `G` in order to form the specific `B(D)`.
class C {}
impl C as J {}

class D {}
impl D as J {}

fn Use() {
  // This calls `G(D)` which forms the specific `B(D)` for the return type.
  // That does a `D as I` lookup to form a FacetValue with an ImplWitness
  // referring to the specific `T as I` ImplDecl with argument `D`. The alias
  // is the FacetValue holding that ImplWitness.
  //
  // The decl of G should has dependency on the specific ImplDecl such that
  // forming accessing the table of ImplWitness can use a resolved `T as I`
  // specific definition with its argument `D`.
  alias D_As_I = C.(I.G)(D).B1;
  // This accesses `F` from the witness table using the `ImplWitness` from
  // the return type of `G(D)`. That needs the specific definition referred
  // to by the `ImplWitness` to be resolved.
  D_As_I.(I.F)();
}

// CHECK:STDOUT: --- require_specific_impl_definition.carbon = $require_specific_impl_definition
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %I.type: type = facet_type <@I> [concrete]
// CHECK:STDOUT:   %Self.185: %I.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %I.WithSelf.F.type.5fbf48.1: type = fn_type @I.WithSelf.F, @I.WithSelf(%Self.185) [symbolic]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %I.WithSelf.F.c321a2.1: %I.WithSelf.F.type.5fbf48.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %I.assoc_type: type = assoc_entity_type @I [concrete]
// CHECK:STDOUT:   %assoc0.c30: %I.assoc_type = assoc_entity element0, @I.WithSelf.%I.WithSelf.F.decl [concrete]
// CHECK:STDOUT:   %J.type: type = facet_type <@J> [concrete]
// CHECK:STDOUT:   %Self.823: %J.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.4a2: type = pattern_type %J.type [concrete]
// CHECK:STDOUT:   %T.patt.332: %pattern_type.4a2 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.823: %J.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.e20: type = facet_access_type %T.823 [symbolic]
// CHECK:STDOUT:   %.212: <witness> = impl_self_witness %T.823, @I [symbolic]
// CHECK:STDOUT:   %I.impl_witness.41b: <witness> = impl_witness @T.as_type.as.I.impl.%I.impl_witness_table, @T.as_type.as.I.impl(%T.823) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.type.bb5: type = fn_type @T.as_type.as.I.impl.F, @T.as_type.as.I.impl(%T.823) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.26f: %T.as_type.as.I.impl.F.type.bb5 = struct_value () [symbolic]
// CHECK:STDOUT:   %I.facet.458: %I.type = facet_value %T.as_type.e20, (%I.impl_witness.41b) [symbolic]
// CHECK:STDOUT:   %I.WithSelf.F.type.ddb: type = fn_type @I.WithSelf.F, @I.WithSelf(%I.facet.458) [symbolic]
// CHECK:STDOUT:   %I.WithSelf.F.390: %I.WithSelf.F.type.ddb = struct_value () [symbolic]
// CHECK:STDOUT:   %pattern_type.f4e: type = pattern_type %I.type [concrete]
// CHECK:STDOUT:   %T.patt.c58: %pattern_type.f4e = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.185: %I.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %UseI.type: type = fn_type @UseI [concrete]
// CHECK:STDOUT:   %UseI: %UseI.type = struct_value () [concrete]
// CHECK:STDOUT:   %I.WithSelf.F.type.5fbf48.2: type = fn_type @I.WithSelf.F, @I.WithSelf(%T.185) [symbolic]
// CHECK:STDOUT:   %I.WithSelf.F.c321a2.2: %I.WithSelf.F.type.5fbf48.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.501: type = facet_access_type %T.185 [symbolic]
// CHECK:STDOUT:   %I.lookup_impl_witness: <witness> = lookup_impl_witness %T.185, @I [symbolic]
// CHECK:STDOUT:   %.dee: type = fn_type_with_self_type %I.WithSelf.F.type.5fbf48.2, %T.185 [symbolic]
// CHECK:STDOUT:   %impl.elem0.7a6: %.dee = impl_witness_access %I.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.bee: <specific function> = specific_impl_function %impl.elem0.7a6, @I.WithSelf.F(%T.185) [symbolic]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %UseJ.type: type = fn_type @UseJ [concrete]
// CHECK:STDOUT:   %UseJ: %UseJ.type = struct_value () [concrete]
// CHECK:STDOUT:   %UseI.specific_fn.998: <specific function> = specific_function %UseI, @UseI(%I.facet.458) [symbolic]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %.ffd: <witness> = impl_self_witness %C, @J [symbolic_self]
// CHECK:STDOUT:   %J.impl_witness: <witness> = impl_witness @C.as.J.impl.%J.impl_witness_table [concrete]
// CHECK:STDOUT:   %J.facet: %J.type = facet_value %C, (%J.impl_witness) [concrete]
// CHECK:STDOUT:   %Use.type: type = fn_type @Use [concrete]
// CHECK:STDOUT:   %Use: %Use.type = struct_value () [concrete]
// CHECK:STDOUT:   %UseJ.specific_fn: <specific function> = specific_function %UseJ, @UseJ(%J.facet) [concrete]
// CHECK:STDOUT:   %.dd7: type = fn_type_with_self_type %I.WithSelf.F.type.ddb, %I.facet.458 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.specific_fn.e04: <specific function> = specific_function %T.as_type.as.I.impl.F.26f, @T.as_type.as.I.impl.F(%T.823) [symbolic]
// CHECK:STDOUT:   %.b7f: <witness> = impl_self_witness %C, @I [symbolic_self]
// CHECK:STDOUT:   %I.impl_witness.7dc: <witness> = impl_witness @T.as_type.as.I.impl.%I.impl_witness_table, @T.as_type.as.I.impl(%J.facet) [concrete]
// CHECK:STDOUT:   %I.facet.786: %I.type = facet_value %C, (%I.impl_witness.7dc) [concrete]
// CHECK:STDOUT:   %UseI.specific_fn.bab: <specific function> = specific_function %UseI, @UseI(%I.facet.786) [concrete]
// CHECK:STDOUT:   %I.WithSelf.F.type.036: type = fn_type @I.WithSelf.F, @I.WithSelf(%I.facet.786) [concrete]
// CHECK:STDOUT:   %.a39: type = fn_type_with_self_type %I.WithSelf.F.type.036, %I.facet.786 [concrete]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.type.833: type = fn_type @T.as_type.as.I.impl.F, @T.as_type.as.I.impl(%J.facet) [concrete]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.52d: %T.as_type.as.I.impl.F.type.833 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.specific_fn.a1a: <specific function> = specific_function %T.as_type.as.I.impl.F.52d, @T.as_type.as.I.impl.F(%J.facet) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .I = %I.decl
// CHECK:STDOUT:     .J = %J.decl
// CHECK:STDOUT:     .UseI = %UseI.decl
// CHECK:STDOUT:     .UseJ = %UseJ.decl
// CHECK:STDOUT:     .C = %C.decl
// CHECK:STDOUT:     .Use = %Use.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %I.decl: type = interface_decl @I [concrete = constants.%I.type] {} {}
// CHECK:STDOUT:   %J.decl: type = interface_decl @J [concrete = constants.%J.type] {} {}
// CHECK:STDOUT:   impl_decl @T.as_type.as.I.impl [concrete] {
// CHECK:STDOUT:     %T.patt.loc7_21.1: %pattern_type.4a2 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc7_21.2 (constants.%T.patt.332)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %T.ref: %J.type = name_ref T, %T.loc7_21.2 [symbolic = %T.loc7_21.1 (constants.%T.823)]
// CHECK:STDOUT:     %T.as_type.loc7_26.2: type = facet_access_type %T.ref [symbolic = %T.as_type.loc7_26.1 (constants.%T.as_type.e20)]
// CHECK:STDOUT:     %.loc7_26: type = converted %T.ref, %T.as_type.loc7_26.2 [symbolic = %T.as_type.loc7_26.1 (constants.%T.as_type.e20)]
// CHECK:STDOUT:     %I.ref: type = name_ref I, file.%I.decl [concrete = constants.%I.type]
// CHECK:STDOUT:     %.loc7_23: type = splice_block %J.ref [concrete = constants.%J.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %J.ref: type = name_ref J, file.%J.decl [concrete = constants.%J.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc7_21.2: %J.type = symbolic_binding T, 0 [symbolic = %T.loc7_21.1 (constants.%T.823)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc7: <witness> = impl_self_witness @T.as_type.as.I.impl.%.loc7_26, @I [symbolic = @T.as_type.as.I.impl.%.loc7_33 (constants.%.212)]
// CHECK:STDOUT:   %UseI.decl: %UseI.type = fn_decl @UseI [concrete = constants.%UseI] {
// CHECK:STDOUT:     %T.patt.loc11_18.1: %pattern_type.f4e = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc11_18.2 (constants.%T.patt.c58)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc11_20: type = splice_block %I.ref [concrete = constants.%I.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %I.ref: type = name_ref I, file.%I.decl [concrete = constants.%I.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc11_18.2: %I.type = symbolic_binding T, 0 [symbolic = %T.loc11_18.1 (constants.%T.185)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %UseJ.decl: %UseJ.type = fn_decl @UseJ [concrete = constants.%UseJ] {
// CHECK:STDOUT:     %T.patt.loc12_18.1: %pattern_type.4a2 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc12_18.2 (constants.%T.patt.332)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc12_20: type = splice_block %J.ref [concrete = constants.%J.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %J.ref: type = name_ref J, file.%J.decl [concrete = constants.%J.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc12_18.2: %J.type = symbolic_binding T, 0 [symbolic = %T.loc12_18.1 (constants.%T.823)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.decl: type = class_decl @C [concrete = constants.%C] {} {}
// CHECK:STDOUT:   impl_decl @C.as.J.impl [concrete] {} {
// CHECK:STDOUT:     %C.ref: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %J.ref: type = name_ref J, file.%J.decl [concrete = constants.%J.type]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc15: <witness> = impl_self_witness @C.as.J.impl.%C.ref, @J [symbolic_self = constants.%.ffd]
// CHECK:STDOUT:   %Use.decl: %Use.type = fn_decl @Use [concrete = constants.%Use] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: interface @I {
// CHECK:STDOUT:   %Self: %I.type = symbolic_binding Self, 0 [symbolic = constants.%Self.185]
// CHECK:STDOUT:   %I.WithSelf.decl = interface_with_self_decl @I [concrete]
// CHECK:STDOUT:
// CHECK:STDOUT: !with Self:
// CHECK:STDOUT:   %I.WithSelf.F.decl: @I.WithSelf.%I.WithSelf.F.type (%I.WithSelf.F.type.5fbf48.1) = fn_decl @I.WithSelf.F [symbolic = @I.WithSelf.%I.WithSelf.F (constants.%I.WithSelf.F.c321a2.1)] {} {}
// CHECK:STDOUT:   %assoc0: %I.assoc_type = assoc_entity element0, %I.WithSelf.F.decl [concrete = constants.%assoc0.c30]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = %Self
// CHECK:STDOUT:   .F = @I.WithSelf.%assoc0
// CHECK:STDOUT:   witness = (@I.WithSelf.%I.WithSelf.F.decl)
// CHECK:STDOUT:
// CHECK:STDOUT: !requires:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: interface @J {
// CHECK:STDOUT:   %Self: %J.type = symbolic_binding Self, 0 [symbolic = constants.%Self.823]
// CHECK:STDOUT:   %J.WithSelf.decl = interface_with_self_decl @J [concrete]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = %Self
// CHECK:STDOUT:   witness = ()
// CHECK:STDOUT:
// CHECK:STDOUT: !requires:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic final impl @T.as_type.as.I.impl(%T.loc7_21.2: %J.type) {
// CHECK:STDOUT:   %T.patt.loc7_21.2: %pattern_type.4a2 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc7_21.2 (constants.%T.patt.332)]
// CHECK:STDOUT:   %T.loc7_21.1: %J.type = symbolic_binding T, 0 [symbolic = %T.loc7_21.1 (constants.%T.823)]
// CHECK:STDOUT:   %T.as_type.loc7_26.1: type = facet_access_type %T.loc7_21.1 [symbolic = %T.as_type.loc7_26.1 (constants.%T.as_type.e20)]
// CHECK:STDOUT:   %.loc7_33: <witness> = impl_self_witness %T.loc7_21.1, @I [symbolic = %.loc7_33 (constants.%.212)]
// CHECK:STDOUT:   %I.impl_witness.loc7_33.2: <witness> = impl_witness %I.impl_witness_table, @T.as_type.as.I.impl(%T.loc7_21.1) [symbolic = %I.impl_witness.loc7_33.2 (constants.%I.impl_witness.41b)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.type: type = fn_type @T.as_type.as.I.impl.F, @T.as_type.as.I.impl(%T.loc7_21.1) [symbolic = %T.as_type.as.I.impl.F.type (constants.%T.as_type.as.I.impl.F.type.bb5)]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F: @T.as_type.as.I.impl.%T.as_type.as.I.impl.F.type (%T.as_type.as.I.impl.F.type.bb5) = struct_value () [symbolic = %T.as_type.as.I.impl.F (constants.%T.as_type.as.I.impl.F.26f)]
// CHECK:STDOUT:
// CHECK:STDOUT:   final impl: %.loc7_26 as %I.ref {
// CHECK:STDOUT:     %T.as_type.as.I.impl.F.decl: @T.as_type.as.I.impl.%T.as_type.as.I.impl.F.type (%T.as_type.as.I.impl.F.type.bb5) = fn_decl @T.as_type.as.I.impl.F [symbolic = @T.as_type.as.I.impl.%T.as_type.as.I.impl.F (constants.%T.as_type.as.I.impl.F.26f)] {} {}
// CHECK:STDOUT:     %I.impl_witness_table = impl_witness_table (%T.as_type.as.I.impl.F.decl), @T.as_type.as.I.impl [concrete]
// CHECK:STDOUT:     %I.impl_witness.loc7_33.1: <witness> = impl_witness %I.impl_witness_table, @T.as_type.as.I.impl(constants.%T.823) [symbolic = %I.impl_witness.loc7_33.2 (constants.%I.impl_witness.41b)]
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .F = %T.as_type.as.I.impl.F.decl
// CHECK:STDOUT:     extend %I.ref
// CHECK:STDOUT:     witness = %I.impl_witness.loc7_33.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @C.as.J.impl: %C.ref as %J.ref {
// CHECK:STDOUT:   %J.impl_witness_table = impl_witness_table (), @C.as.J.impl [concrete]
// CHECK:STDOUT:   %J.impl_witness: <witness> = impl_witness %J.impl_witness_table [concrete = constants.%J.impl_witness]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   extend %J.ref
// CHECK:STDOUT:   witness = %J.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @C {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type.357]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%C
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @I.WithSelf.F(@I.%Self: %I.type) {
// CHECK:STDOUT:   fn();
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @T.as_type.as.I.impl.F(@T.as_type.as.I.impl.%T.loc7_21.2: %J.type) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @UseI(%T.loc11_18.2: %I.type) {
// CHECK:STDOUT:   %T.patt.loc11_18.2: %pattern_type.f4e = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc11_18.2 (constants.%T.patt.c58)]
// CHECK:STDOUT:   %T.loc11_18.1: %I.type = symbolic_binding T, 0 [symbolic = %T.loc11_18.1 (constants.%T.185)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.loc11_26.2: type = facet_access_type %T.loc11_18.1 [symbolic = %T.as_type.loc11_26.2 (constants.%T.as_type.501)]
// CHECK:STDOUT:   %I.WithSelf.F.type: type = fn_type @I.WithSelf.F, @I.WithSelf(%T.loc11_18.1) [symbolic = %I.WithSelf.F.type (constants.%I.WithSelf.F.type.5fbf48.2)]
// CHECK:STDOUT:   %.loc11_26.2: type = fn_type_with_self_type %I.WithSelf.F.type, %T.loc11_18.1 [symbolic = %.loc11_26.2 (constants.%.dee)]
// CHECK:STDOUT:   %I.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc11_18.1, @I [symbolic = %I.lookup_impl_witness (constants.%I.lookup_impl_witness)]
// CHECK:STDOUT:   %impl.elem0.loc11_26.2: @UseI.%.loc11_26.2 (%.dee) = impl_witness_access %I.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc11_26.2 (constants.%impl.elem0.7a6)]
// CHECK:STDOUT:   %specific_impl_fn.loc11_26.2: <specific function> = specific_impl_function %impl.elem0.loc11_26.2, @I.WithSelf.F(%T.loc11_18.1) [symbolic = %specific_impl_fn.loc11_26.2 (constants.%specific_impl_fn.bee)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %T.ref: %I.type = name_ref T, %T.loc11_18.2 [symbolic = %T.loc11_18.1 (constants.%T.185)]
// CHECK:STDOUT:     %T.as_type.loc11_26.1: type = facet_access_type %T.ref [symbolic = %T.as_type.loc11_26.2 (constants.%T.as_type.501)]
// CHECK:STDOUT:     %.loc11_26.1: type = converted %T.ref, %T.as_type.loc11_26.1 [symbolic = %T.as_type.loc11_26.2 (constants.%T.as_type.501)]
// CHECK:STDOUT:     %F.ref: %I.assoc_type = name_ref F, @I.WithSelf.%assoc0 [concrete = constants.%assoc0.c30]
// CHECK:STDOUT:     %impl.elem0.loc11_26.1: @UseI.%.loc11_26.2 (%.dee) = impl_witness_access constants.%I.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc11_26.2 (constants.%impl.elem0.7a6)]
// CHECK:STDOUT:     %specific_impl_fn.loc11_26.1: <specific function> = specific_impl_function %impl.elem0.loc11_26.1, @I.WithSelf.F(constants.%T.185) [symbolic = %specific_impl_fn.loc11_26.2 (constants.%specific_impl_fn.bee)]
// CHECK:STDOUT:     %I.WithSelf.F.call: init %empty_tuple.type = call %specific_impl_fn.loc11_26.1()
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @UseJ(%T.loc12_18.2: %J.type) {
// CHECK:STDOUT:   %T.patt.loc12_18.2: %pattern_type.4a2 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc12_18.2 (constants.%T.patt.332)]
// CHECK:STDOUT:   %T.loc12_18.1: %J.type = symbolic_binding T, 0 [symbolic = %T.loc12_18.1 (constants.%T.823)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.loc12_31.2: type = facet_access_type %T.loc12_18.1 [symbolic = %T.as_type.loc12_31.2 (constants.%T.as_type.e20)]
// CHECK:STDOUT:   %I.impl_witness: <witness> = impl_witness @T.as_type.as.I.impl.%I.impl_witness_table, @T.as_type.as.I.impl(%T.loc12_18.1) [symbolic = %I.impl_witness (constants.%I.impl_witness.41b)]
// CHECK:STDOUT:   %I.facet.loc12_31.2: %I.type = facet_value %T.as_type.loc12_31.2, (%I.impl_witness) [symbolic = %I.facet.loc12_31.2 (constants.%I.facet.458)]
// CHECK:STDOUT:   %UseI.specific_fn.loc12_25.2: <specific function> = specific_function constants.%UseI, @UseI(%I.facet.loc12_31.2) [symbolic = %UseI.specific_fn.loc12_25.2 (constants.%UseI.specific_fn.998)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %UseI.ref: %UseI.type = name_ref UseI, file.%UseI.decl [concrete = constants.%UseI]
// CHECK:STDOUT:     %T.ref: %J.type = name_ref T, %T.loc12_18.2 [symbolic = %T.loc12_18.1 (constants.%T.823)]
// CHECK:STDOUT:     %T.as_type.loc12_31.1: type = facet_access_type %T.ref [symbolic = %T.as_type.loc12_31.2 (constants.%T.as_type.e20)]
// CHECK:STDOUT:     %I.facet.loc12_31.1: %I.type = facet_value %T.as_type.loc12_31.1, (constants.%I.impl_witness.41b) [symbolic = %I.facet.loc12_31.2 (constants.%I.facet.458)]
// CHECK:STDOUT:     %.loc12_31: %I.type = converted %T.ref, %I.facet.loc12_31.1 [symbolic = %I.facet.loc12_31.2 (constants.%I.facet.458)]
// CHECK:STDOUT:     %UseI.specific_fn.loc12_25.1: <specific function> = specific_function %UseI.ref, @UseI(constants.%I.facet.458) [symbolic = %UseI.specific_fn.loc12_25.2 (constants.%UseI.specific_fn.998)]
// CHECK:STDOUT:     %UseI.call: init %empty_tuple.type = call %UseI.specific_fn.loc12_25.1()
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Use() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %UseJ.ref: %UseJ.type = name_ref UseJ, file.%UseJ.decl [concrete = constants.%UseJ]
// CHECK:STDOUT:   %C.ref: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:   %J.facet: %J.type = facet_value %C.ref, (constants.%J.impl_witness) [concrete = constants.%J.facet]
// CHECK:STDOUT:   %.loc16: %J.type = converted %C.ref, %J.facet [concrete = constants.%J.facet]
// CHECK:STDOUT:   %UseJ.specific_fn: <specific function> = specific_function %UseJ.ref, @UseJ(constants.%J.facet) [concrete = constants.%UseJ.specific_fn]
// CHECK:STDOUT:   %UseJ.call: init %empty_tuple.type = call %UseJ.specific_fn()
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf(constants.%Self.185) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Self => constants.%Self.185
// CHECK:STDOUT:   %I.WithSelf.F.type => constants.%I.WithSelf.F.type.5fbf48.1
// CHECK:STDOUT:   %I.WithSelf.F => constants.%I.WithSelf.F.c321a2.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf.F(constants.%Self.185) {}
// CHECK:STDOUT:
// CHECK:STDOUT: specific @J.WithSelf(constants.%Self.823) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @T.as_type.as.I.impl(constants.%T.823) {
// CHECK:STDOUT:   %T.patt.loc7_21.2 => constants.%T.patt.332
// CHECK:STDOUT:   %T.loc7_21.1 => constants.%T.823
// CHECK:STDOUT:   %T.as_type.loc7_26.1 => constants.%T.as_type.e20
// CHECK:STDOUT:   %.loc7_33 => constants.%.212
// CHECK:STDOUT:   %I.impl_witness.loc7_33.2 => constants.%I.impl_witness.41b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.type => constants.%T.as_type.as.I.impl.F.type.bb5
// CHECK:STDOUT:   %T.as_type.as.I.impl.F => constants.%T.as_type.as.I.impl.F.26f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @T.as_type.as.I.impl.F(constants.%T.823) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf(constants.%I.facet.458) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Self => constants.%I.facet.458
// CHECK:STDOUT:   %I.WithSelf.F.type => constants.%I.WithSelf.F.type.ddb
// CHECK:STDOUT:   %I.WithSelf.F => constants.%I.WithSelf.F.390
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf.F(constants.%I.facet.458) {}
// CHECK:STDOUT:
// CHECK:STDOUT: specific @UseI(constants.%T.185) {
// CHECK:STDOUT:   %T.patt.loc11_18.2 => constants.%T.patt.c58
// CHECK:STDOUT:   %T.loc11_18.1 => constants.%T.185
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf(constants.%T.185) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Self => constants.%T.185
// CHECK:STDOUT:   %I.WithSelf.F.type => constants.%I.WithSelf.F.type.5fbf48.2
// CHECK:STDOUT:   %I.WithSelf.F => constants.%I.WithSelf.F.c321a2.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf.F(constants.%T.185) {}
// CHECK:STDOUT:
// CHECK:STDOUT: specific @UseJ(constants.%T.823) {
// CHECK:STDOUT:   %T.patt.loc12_18.2 => constants.%T.patt.332
// CHECK:STDOUT:   %T.loc12_18.1 => constants.%T.823
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @UseI(constants.%I.facet.458) {
// CHECK:STDOUT:   %T.patt.loc11_18.2 => constants.%T.patt.c58
// CHECK:STDOUT:   %T.loc11_18.1 => constants.%I.facet.458
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.loc11_26.2 => constants.%T.as_type.e20
// CHECK:STDOUT:   %I.WithSelf.F.type => constants.%I.WithSelf.F.type.ddb
// CHECK:STDOUT:   %.loc11_26.2 => constants.%.dd7
// CHECK:STDOUT:   %I.lookup_impl_witness => constants.%I.impl_witness.41b
// CHECK:STDOUT:   %impl.elem0.loc11_26.2 => constants.%T.as_type.as.I.impl.F.26f
// CHECK:STDOUT:   %specific_impl_fn.loc11_26.2 => constants.%T.as_type.as.I.impl.F.specific_fn.e04
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @J.WithSelf(constants.%J.facet) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @UseJ(constants.%J.facet) {
// CHECK:STDOUT:   %T.patt.loc12_18.2 => constants.%T.patt.332
// CHECK:STDOUT:   %T.loc12_18.1 => constants.%J.facet
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.loc12_31.2 => constants.%C
// CHECK:STDOUT:   %I.impl_witness => constants.%I.impl_witness.7dc
// CHECK:STDOUT:   %I.facet.loc12_31.2 => constants.%I.facet.786
// CHECK:STDOUT:   %UseI.specific_fn.loc12_25.2 => constants.%UseI.specific_fn.bab
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @T.as_type.as.I.impl(constants.%J.facet) {
// CHECK:STDOUT:   %T.patt.loc7_21.2 => constants.%T.patt.332
// CHECK:STDOUT:   %T.loc7_21.1 => constants.%J.facet
// CHECK:STDOUT:   %T.as_type.loc7_26.1 => constants.%C
// CHECK:STDOUT:   %.loc7_33 => constants.%.b7f
// CHECK:STDOUT:   %I.impl_witness.loc7_33.2 => constants.%I.impl_witness.7dc
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.type => constants.%T.as_type.as.I.impl.F.type.833
// CHECK:STDOUT:   %T.as_type.as.I.impl.F => constants.%T.as_type.as.I.impl.F.52d
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @UseI(constants.%I.facet.786) {
// CHECK:STDOUT:   %T.patt.loc11_18.2 => constants.%T.patt.c58
// CHECK:STDOUT:   %T.loc11_18.1 => constants.%I.facet.786
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.loc11_26.2 => constants.%C
// CHECK:STDOUT:   %I.WithSelf.F.type => constants.%I.WithSelf.F.type.036
// CHECK:STDOUT:   %.loc11_26.2 => constants.%.a39
// CHECK:STDOUT:   %I.lookup_impl_witness => constants.%I.impl_witness.7dc
// CHECK:STDOUT:   %impl.elem0.loc11_26.2 => constants.%T.as_type.as.I.impl.F.52d
// CHECK:STDOUT:   %specific_impl_fn.loc11_26.2 => constants.%T.as_type.as.I.impl.F.specific_fn.a1a
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf(constants.%I.facet.786) {}
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf.F(constants.%I.facet.786) {}
// CHECK:STDOUT:
// CHECK:STDOUT: specific @T.as_type.as.I.impl.F(constants.%J.facet) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- require_specific_impl_definition_from_symbolic_impl_in_class_definition.carbon = $require_specific_impl_definition_from_symbolic_impl_in_class_definition
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %I.type: type = facet_type <@I> [concrete]
// CHECK:STDOUT:   %Self.185: %I.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %I.WithSelf.F.type.5fb: type = fn_type @I.WithSelf.F, @I.WithSelf(%Self.185) [symbolic]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %I.WithSelf.F.c32: %I.WithSelf.F.type.5fb = struct_value () [symbolic]
// CHECK:STDOUT:   %I.assoc_type: type = assoc_entity_type @I [concrete]
// CHECK:STDOUT:   %assoc0.c30: %I.assoc_type = assoc_entity element0, @I.WithSelf.%I.WithSelf.F.decl [concrete]
// CHECK:STDOUT:   %J.type: type = facet_type <@J> [concrete]
// CHECK:STDOUT:   %Self.823: %J.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.4a2: type = pattern_type %J.type [concrete]
// CHECK:STDOUT:   %T.patt.332: %pattern_type.4a2 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.823: %J.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.e20: type = facet_access_type %T.823 [symbolic]
// CHECK:STDOUT:   %.21282e.1: <witness> = impl_self_witness %T.823, @I [symbolic]
// CHECK:STDOUT:   %I.impl_witness.41b11d.1: <witness> = impl_witness @T.as_type.as.I.impl.%I.impl_witness_table, @T.as_type.as.I.impl(%T.823) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.type.bb5: type = fn_type @T.as_type.as.I.impl.F, @T.as_type.as.I.impl(%T.823) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.26f: %T.as_type.as.I.impl.F.type.bb5 = struct_value () [symbolic]
// CHECK:STDOUT:   %I.facet.4582f7.1: %I.type = facet_value %T.as_type.e20, (%I.impl_witness.41b11d.1) [symbolic]
// CHECK:STDOUT:   %I.WithSelf.F.type.ddb: type = fn_type @I.WithSelf.F, @I.WithSelf(%I.facet.4582f7.1) [symbolic]
// CHECK:STDOUT:   %I.WithSelf.F.390: %I.WithSelf.F.type.ddb = struct_value () [symbolic]
// CHECK:STDOUT:   %pattern_type.f4e: type = pattern_type %I.type [concrete]
// CHECK:STDOUT:   %U.patt: %pattern_type.f4e = symbolic_binding_pattern U, 0 [symbolic]
// CHECK:STDOUT:   %U: %I.type = symbolic_binding U, 0 [symbolic]
// CHECK:STDOUT:   %B.type: type = parameterized_class_name_type @B [concrete]
// CHECK:STDOUT:   %B.generic: %B.type = struct_value () [concrete]
// CHECK:STDOUT:   %B.043: type = class_type @B, @B(%U) [symbolic]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %V.patt: %pattern_type.4a2 = symbolic_binding_pattern V, 0 [symbolic]
// CHECK:STDOUT:   %V: %J.type = symbolic_binding V, 0 [symbolic]
// CHECK:STDOUT:   %C.type: type = parameterized_class_name_type @C [concrete]
// CHECK:STDOUT:   %C.generic: %C.type = struct_value () [concrete]
// CHECK:STDOUT:   %C.f63: type = class_type @C, @C(%V) [symbolic]
// CHECK:STDOUT:   %V.as_type: type = facet_access_type %V [symbolic]
// CHECK:STDOUT:   %.21282e.2: <witness> = impl_self_witness %V, @I [symbolic]
// CHECK:STDOUT:   %I.impl_witness.41b11d.2: <witness> = impl_witness @T.as_type.as.I.impl.%I.impl_witness_table, @T.as_type.as.I.impl(%V) [symbolic]
// CHECK:STDOUT:   %I.facet.4582f7.2: %I.type = facet_value %V.as_type, (%I.impl_witness.41b11d.2) [symbolic]
// CHECK:STDOUT:   %B.2f0: type = class_type @B, @B(%I.facet.4582f7.2) [symbolic]
// CHECK:STDOUT:   %require_complete.e6e: <witness> = require_complete_type %B.2f0 [symbolic]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %.b77: <witness> = impl_self_witness %D, @J [symbolic_self]
// CHECK:STDOUT:   %J.impl_witness: <witness> = impl_witness @D.as.J.impl.%J.impl_witness_table [concrete]
// CHECK:STDOUT:   %J.facet: %J.type = facet_value %D, (%J.impl_witness) [concrete]
// CHECK:STDOUT:   %Use.type: type = fn_type @Use [concrete]
// CHECK:STDOUT:   %Use: %Use.type = struct_value () [concrete]
// CHECK:STDOUT:   %C.e2c: type = class_type @C, @C(%J.facet) [concrete]
// CHECK:STDOUT:   %.393: <witness> = impl_self_witness %D, @I [symbolic_self]
// CHECK:STDOUT:   %I.impl_witness.8dd: <witness> = impl_witness @T.as_type.as.I.impl.%I.impl_witness_table, @T.as_type.as.I.impl(%J.facet) [concrete]
// CHECK:STDOUT:   %I.facet.8ec: %I.type = facet_value %D, (%I.impl_witness.8dd) [concrete]
// CHECK:STDOUT:   %B.250: type = class_type @B, @B(%I.facet.8ec) [concrete]
// CHECK:STDOUT:   %I.WithSelf.F.type.e10: type = fn_type @I.WithSelf.F, @I.WithSelf(%I.facet.8ec) [concrete]
// CHECK:STDOUT:   %I.WithSelf.F.425: %I.WithSelf.F.type.e10 = struct_value () [concrete]
// CHECK:STDOUT:   %.56d: type = fn_type_with_self_type %I.WithSelf.F.type.e10, %I.facet.8ec [concrete]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.type.653: type = fn_type @T.as_type.as.I.impl.F, @T.as_type.as.I.impl(%J.facet) [concrete]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.b36: %T.as_type.as.I.impl.F.type.653 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.specific_fn: <specific function> = specific_function %T.as_type.as.I.impl.F.b36, @T.as_type.as.I.impl.F(%J.facet) [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .I = %I.decl
// CHECK:STDOUT:     .J = %J.decl
// CHECK:STDOUT:     .B = %B.decl
// CHECK:STDOUT:     .C = %C.decl
// CHECK:STDOUT:     .D = %D.decl
// CHECK:STDOUT:     .Use = %Use.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %I.decl: type = interface_decl @I [concrete = constants.%I.type] {} {}
// CHECK:STDOUT:   %J.decl: type = interface_decl @J [concrete = constants.%J.type] {} {}
// CHECK:STDOUT:   impl_decl @T.as_type.as.I.impl [concrete] {
// CHECK:STDOUT:     %T.patt.loc7_21.1: %pattern_type.4a2 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc7_21.2 (constants.%T.patt.332)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %T.ref: %J.type = name_ref T, %T.loc7_21.2 [symbolic = %T.loc7_21.1 (constants.%T.823)]
// CHECK:STDOUT:     %T.as_type.loc7_26.2: type = facet_access_type %T.ref [symbolic = %T.as_type.loc7_26.1 (constants.%T.as_type.e20)]
// CHECK:STDOUT:     %.loc7_26: type = converted %T.ref, %T.as_type.loc7_26.2 [symbolic = %T.as_type.loc7_26.1 (constants.%T.as_type.e20)]
// CHECK:STDOUT:     %I.ref: type = name_ref I, file.%I.decl [concrete = constants.%I.type]
// CHECK:STDOUT:     %.loc7_23: type = splice_block %J.ref [concrete = constants.%J.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %J.ref: type = name_ref J, file.%J.decl [concrete = constants.%J.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc7_21.2: %J.type = symbolic_binding T, 0 [symbolic = %T.loc7_21.1 (constants.%T.823)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc7: <witness> = impl_self_witness @T.as_type.as.I.impl.%.loc7_26, @I [symbolic = @T.as_type.as.I.impl.%.loc7_33 (constants.%.21282e.1)]
// CHECK:STDOUT:   %B.decl: %B.type = class_decl @B [concrete = constants.%B.generic] {
// CHECK:STDOUT:     %U.patt.loc9_10.1: %pattern_type.f4e = symbolic_binding_pattern U, 0 [symbolic = %U.patt.loc9_10.2 (constants.%U.patt)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc9: type = splice_block %I.ref [concrete = constants.%I.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %I.ref: type = name_ref I, file.%I.decl [concrete = constants.%I.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %U.loc9_10.2: %I.type = symbolic_binding U, 0 [symbolic = %U.loc9_10.1 (constants.%U)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.decl: %C.type = class_decl @C [concrete = constants.%C.generic] {
// CHECK:STDOUT:     %V.patt.loc13_10.1: %pattern_type.4a2 = symbolic_binding_pattern V, 0 [symbolic = %V.patt.loc13_10.2 (constants.%V.patt)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc13: type = splice_block %J.ref [concrete = constants.%J.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %J.ref: type = name_ref J, file.%J.decl [concrete = constants.%J.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %V.loc13_10.2: %J.type = symbolic_binding V, 0 [symbolic = %V.loc13_10.1 (constants.%V)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %D.decl: type = class_decl @D [concrete = constants.%D] {} {}
// CHECK:STDOUT:   impl_decl @D.as.J.impl [concrete] {} {
// CHECK:STDOUT:     %D.ref: type = name_ref D, file.%D.decl [concrete = constants.%D]
// CHECK:STDOUT:     %J.ref: type = name_ref J, file.%J.decl [concrete = constants.%J.type]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc20: <witness> = impl_self_witness @D.as.J.impl.%D.ref, @J [symbolic_self = constants.%.b77]
// CHECK:STDOUT:   %Use.decl: %Use.type = fn_decl @Use [concrete = constants.%Use] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: interface @I {
// CHECK:STDOUT:   %Self: %I.type = symbolic_binding Self, 0 [symbolic = constants.%Self.185]
// CHECK:STDOUT:   %I.WithSelf.decl = interface_with_self_decl @I [concrete]
// CHECK:STDOUT:
// CHECK:STDOUT: !with Self:
// CHECK:STDOUT:   %I.WithSelf.F.decl: @I.WithSelf.%I.WithSelf.F.type (%I.WithSelf.F.type.5fb) = fn_decl @I.WithSelf.F [symbolic = @I.WithSelf.%I.WithSelf.F (constants.%I.WithSelf.F.c32)] {} {}
// CHECK:STDOUT:   %assoc0: %I.assoc_type = assoc_entity element0, %I.WithSelf.F.decl [concrete = constants.%assoc0.c30]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = %Self
// CHECK:STDOUT:   .F = @I.WithSelf.%assoc0
// CHECK:STDOUT:   witness = (@I.WithSelf.%I.WithSelf.F.decl)
// CHECK:STDOUT:
// CHECK:STDOUT: !requires:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: interface @J {
// CHECK:STDOUT:   %Self: %J.type = symbolic_binding Self, 0 [symbolic = constants.%Self.823]
// CHECK:STDOUT:   %J.WithSelf.decl = interface_with_self_decl @J [concrete]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = %Self
// CHECK:STDOUT:   witness = ()
// CHECK:STDOUT:
// CHECK:STDOUT: !requires:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic final impl @T.as_type.as.I.impl(%T.loc7_21.2: %J.type) {
// CHECK:STDOUT:   %T.patt.loc7_21.2: %pattern_type.4a2 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc7_21.2 (constants.%T.patt.332)]
// CHECK:STDOUT:   %T.loc7_21.1: %J.type = symbolic_binding T, 0 [symbolic = %T.loc7_21.1 (constants.%T.823)]
// CHECK:STDOUT:   %T.as_type.loc7_26.1: type = facet_access_type %T.loc7_21.1 [symbolic = %T.as_type.loc7_26.1 (constants.%T.as_type.e20)]
// CHECK:STDOUT:   %.loc7_33: <witness> = impl_self_witness %T.loc7_21.1, @I [symbolic = %.loc7_33 (constants.%.21282e.1)]
// CHECK:STDOUT:   %I.impl_witness.loc7_33.2: <witness> = impl_witness %I.impl_witness_table, @T.as_type.as.I.impl(%T.loc7_21.1) [symbolic = %I.impl_witness.loc7_33.2 (constants.%I.impl_witness.41b11d.1)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.type: type = fn_type @T.as_type.as.I.impl.F, @T.as_type.as.I.impl(%T.loc7_21.1) [symbolic = %T.as_type.as.I.impl.F.type (constants.%T.as_type.as.I.impl.F.type.bb5)]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F: @T.as_type.as.I.impl.%T.as_type.as.I.impl.F.type (%T.as_type.as.I.impl.F.type.bb5) = struct_value () [symbolic = %T.as_type.as.I.impl.F (constants.%T.as_type.as.I.impl.F.26f)]
// CHECK:STDOUT:
// CHECK:STDOUT:   final impl: %.loc7_26 as %I.ref {
// CHECK:STDOUT:     %T.as_type.as.I.impl.F.decl: @T.as_type.as.I.impl.%T.as_type.as.I.impl.F.type (%T.as_type.as.I.impl.F.type.bb5) = fn_decl @T.as_type.as.I.impl.F [symbolic = @T.as_type.as.I.impl.%T.as_type.as.I.impl.F (constants.%T.as_type.as.I.impl.F.26f)] {} {}
// CHECK:STDOUT:     %I.impl_witness_table = impl_witness_table (%T.as_type.as.I.impl.F.decl), @T.as_type.as.I.impl [concrete]
// CHECK:STDOUT:     %I.impl_witness.loc7_33.1: <witness> = impl_witness %I.impl_witness_table, @T.as_type.as.I.impl(constants.%T.823) [symbolic = %I.impl_witness.loc7_33.2 (constants.%I.impl_witness.41b11d.1)]
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .F = %T.as_type.as.I.impl.F.decl
// CHECK:STDOUT:     extend %I.ref
// CHECK:STDOUT:     witness = %I.impl_witness.loc7_33.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @D.as.J.impl: %D.ref as %J.ref {
// CHECK:STDOUT:   %J.impl_witness_table = impl_witness_table (), @D.as.J.impl [concrete]
// CHECK:STDOUT:   %J.impl_witness: <witness> = impl_witness %J.impl_witness_table [concrete = constants.%J.impl_witness]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   extend %J.ref
// CHECK:STDOUT:   witness = %J.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @B(%U.loc9_10.2: %I.type) {
// CHECK:STDOUT:   %U.patt.loc9_10.2: %pattern_type.f4e = symbolic_binding_pattern U, 0 [symbolic = %U.patt.loc9_10.2 (constants.%U.patt)]
// CHECK:STDOUT:   %U.loc9_10.1: %I.type = symbolic_binding U, 0 [symbolic = %U.loc9_10.1 (constants.%U)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     %.loc10: %I.type = specific_constant %U.loc9_10.2, @B(constants.%U) [symbolic = %U.loc9_10.1 (constants.%U)]
// CHECK:STDOUT:     %U.ref: %I.type = name_ref U, %.loc10 [symbolic = %U.loc9_10.1 (constants.%U)]
// CHECK:STDOUT:     %B1: %I.type = alias_binding B1, %U.ref [symbolic = %U.loc9_10.1 (constants.%U)]
// CHECK:STDOUT:     %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type.357]
// CHECK:STDOUT:     complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%B.043
// CHECK:STDOUT:     .U = <poisoned>
// CHECK:STDOUT:     .B1 = %B1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @C(%V.loc13_10.2: %J.type) {
// CHECK:STDOUT:   %V.patt.loc13_10.2: %pattern_type.4a2 = symbolic_binding_pattern V, 0 [symbolic = %V.patt.loc13_10.2 (constants.%V.patt)]
// CHECK:STDOUT:   %V.loc13_10.1: %J.type = symbolic_binding V, 0 [symbolic = %V.loc13_10.1 (constants.%V)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %V.as_type.loc16_17.2: type = facet_access_type %V.loc13_10.1 [symbolic = %V.as_type.loc16_17.2 (constants.%V.as_type)]
// CHECK:STDOUT:   %I.impl_witness: <witness> = impl_witness @T.as_type.as.I.impl.%I.impl_witness_table, @T.as_type.as.I.impl(%V.loc13_10.1) [symbolic = %I.impl_witness (constants.%I.impl_witness.41b11d.2)]
// CHECK:STDOUT:   %I.facet.loc16_17.2: %I.type = facet_value %V.as_type.loc16_17.2, (%I.impl_witness) [symbolic = %I.facet.loc16_17.2 (constants.%I.facet.4582f7.2)]
// CHECK:STDOUT:   %B.loc16_17.2: type = class_type @B, @B(%I.facet.loc16_17.2) [symbolic = %B.loc16_17.2 (constants.%B.2f0)]
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %B.loc16_17.2 [symbolic = %require_complete (constants.%require_complete.e6e)]
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     %B.ref: %B.type = name_ref B, file.%B.decl [concrete = constants.%B.generic]
// CHECK:STDOUT:     %.loc16_16: %J.type = specific_constant %V.loc13_10.2, @C(constants.%V) [symbolic = %V.loc13_10.1 (constants.%V)]
// CHECK:STDOUT:     %V.ref: %J.type = name_ref V, %.loc16_16 [symbolic = %V.loc13_10.1 (constants.%V)]
// CHECK:STDOUT:     %V.as_type.loc16_17.1: type = facet_access_type %V.ref [symbolic = %V.as_type.loc16_17.2 (constants.%V.as_type)]
// CHECK:STDOUT:     %I.facet.loc16_17.1: %I.type = facet_value %V.as_type.loc16_17.1, (constants.%I.impl_witness.41b11d.2) [symbolic = %I.facet.loc16_17.2 (constants.%I.facet.4582f7.2)]
// CHECK:STDOUT:     %.loc16_17: %I.type = converted %V.ref, %I.facet.loc16_17.1 [symbolic = %I.facet.loc16_17.2 (constants.%I.facet.4582f7.2)]
// CHECK:STDOUT:     %B.loc16_17.1: type = class_type @B, @B(constants.%I.facet.4582f7.2) [symbolic = %B.loc16_17.2 (constants.%B.2f0)]
// CHECK:STDOUT:     %.loc16_18: %I.type = specific_constant @B.%B1, @B(constants.%I.facet.4582f7.2) [symbolic = %I.facet.loc16_17.2 (constants.%I.facet.4582f7.2)]
// CHECK:STDOUT:     %B1.ref: %I.type = name_ref B1, %.loc16_18 [symbolic = %I.facet.loc16_17.2 (constants.%I.facet.4582f7.2)]
// CHECK:STDOUT:     %C1: %I.type = alias_binding C1, %B1.ref [symbolic = %I.facet.loc16_17.2 (constants.%I.facet.4582f7.2)]
// CHECK:STDOUT:     %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type.357]
// CHECK:STDOUT:     complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%C.f63
// CHECK:STDOUT:     .B = <poisoned>
// CHECK:STDOUT:     .V = <poisoned>
// CHECK:STDOUT:     .C1 = %C1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @D {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type.357]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%D
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @I.WithSelf.F(@I.%Self: %I.type) {
// CHECK:STDOUT:   fn();
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @T.as_type.as.I.impl.F(@T.as_type.as.I.impl.%T.loc7_21.2: %J.type) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Use() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %C.ref: %C.type = name_ref C, file.%C.decl [concrete = constants.%C.generic]
// CHECK:STDOUT:   %D.ref: type = name_ref D, file.%D.decl [concrete = constants.%D]
// CHECK:STDOUT:   %J.facet: %J.type = facet_value %D.ref, (constants.%J.impl_witness) [concrete = constants.%J.facet]
// CHECK:STDOUT:   %.loc26_17: %J.type = converted %D.ref, %J.facet [concrete = constants.%J.facet]
// CHECK:STDOUT:   %C: type = class_type @C, @C(constants.%J.facet) [concrete = constants.%C.e2c]
// CHECK:STDOUT:   %.loc26_18: %I.type = specific_constant @C.%C1, @C(constants.%J.facet) [concrete = constants.%I.facet.8ec]
// CHECK:STDOUT:   %C1.ref.loc26: %I.type = name_ref C1, %.loc26_18 [concrete = constants.%I.facet.8ec]
// CHECK:STDOUT:   %C1: %I.type = alias_binding C1, %C1.ref.loc26 [concrete = constants.%I.facet.8ec]
// CHECK:STDOUT:   %C1.ref.loc30: %I.type = name_ref C1, %C1 [concrete = constants.%I.facet.8ec]
// CHECK:STDOUT:   %I.ref: type = name_ref I, file.%I.decl [concrete = constants.%I.type]
// CHECK:STDOUT:   %F.ref: %I.assoc_type = name_ref F, @I.WithSelf.%assoc0 [concrete = constants.%assoc0.c30]
// CHECK:STDOUT:   %impl.elem0: %.56d = impl_witness_access constants.%I.impl_witness.8dd, element0 [concrete = constants.%T.as_type.as.I.impl.F.b36]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @T.as_type.as.I.impl.F(constants.%J.facet) [concrete = constants.%T.as_type.as.I.impl.F.specific_fn]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.call: init %empty_tuple.type = call %specific_fn()
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc30(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf(constants.%Self.185) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Self => constants.%Self.185
// CHECK:STDOUT:   %I.WithSelf.F.type => constants.%I.WithSelf.F.type.5fb
// CHECK:STDOUT:   %I.WithSelf.F => constants.%I.WithSelf.F.c32
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf.F(constants.%Self.185) {}
// CHECK:STDOUT:
// CHECK:STDOUT: specific @J.WithSelf(constants.%Self.823) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @T.as_type.as.I.impl(constants.%T.823) {
// CHECK:STDOUT:   %T.patt.loc7_21.2 => constants.%T.patt.332
// CHECK:STDOUT:   %T.loc7_21.1 => constants.%T.823
// CHECK:STDOUT:   %T.as_type.loc7_26.1 => constants.%T.as_type.e20
// CHECK:STDOUT:   %.loc7_33 => constants.%.21282e.1
// CHECK:STDOUT:   %I.impl_witness.loc7_33.2 => constants.%I.impl_witness.41b11d.1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.type => constants.%T.as_type.as.I.impl.F.type.bb5
// CHECK:STDOUT:   %T.as_type.as.I.impl.F => constants.%T.as_type.as.I.impl.F.26f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @T.as_type.as.I.impl.F(constants.%T.823) {}
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf(constants.%I.facet.4582f7.1) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Self => constants.%I.facet.4582f7.1
// CHECK:STDOUT:   %I.WithSelf.F.type => constants.%I.WithSelf.F.type.ddb
// CHECK:STDOUT:   %I.WithSelf.F => constants.%I.WithSelf.F.390
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf.F(constants.%I.facet.4582f7.1) {}
// CHECK:STDOUT:
// CHECK:STDOUT: specific @B(constants.%U) {
// CHECK:STDOUT:   %U.patt.loc9_10.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc9_10.1 => constants.%U
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @C(constants.%V) {
// CHECK:STDOUT:   %V.patt.loc13_10.2 => constants.%V.patt
// CHECK:STDOUT:   %V.loc13_10.1 => constants.%V
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @T.as_type.as.I.impl(constants.%V) {
// CHECK:STDOUT:   %T.patt.loc7_21.2 => constants.%T.patt.332
// CHECK:STDOUT:   %T.loc7_21.1 => constants.%V
// CHECK:STDOUT:   %T.as_type.loc7_26.1 => constants.%V.as_type
// CHECK:STDOUT:   %.loc7_33 => constants.%.21282e.2
// CHECK:STDOUT:   %I.impl_witness.loc7_33.2 => constants.%I.impl_witness.41b11d.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @B(constants.%I.facet.4582f7.2) {
// CHECK:STDOUT:   %U.patt.loc9_10.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc9_10.1 => constants.%I.facet.4582f7.2
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @J.WithSelf(constants.%J.facet) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @C(constants.%J.facet) {
// CHECK:STDOUT:   %V.patt.loc13_10.2 => constants.%V.patt
// CHECK:STDOUT:   %V.loc13_10.1 => constants.%J.facet
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %V.as_type.loc16_17.2 => constants.%D
// CHECK:STDOUT:   %I.impl_witness => constants.%I.impl_witness.8dd
// CHECK:STDOUT:   %I.facet.loc16_17.2 => constants.%I.facet.8ec
// CHECK:STDOUT:   %B.loc16_17.2 => constants.%B.250
// CHECK:STDOUT:   %require_complete => constants.%complete_type.357
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @T.as_type.as.I.impl(constants.%J.facet) {
// CHECK:STDOUT:   %T.patt.loc7_21.2 => constants.%T.patt.332
// CHECK:STDOUT:   %T.loc7_21.1 => constants.%J.facet
// CHECK:STDOUT:   %T.as_type.loc7_26.1 => constants.%D
// CHECK:STDOUT:   %.loc7_33 => constants.%.393
// CHECK:STDOUT:   %I.impl_witness.loc7_33.2 => constants.%I.impl_witness.8dd
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.type => constants.%T.as_type.as.I.impl.F.type.653
// CHECK:STDOUT:   %T.as_type.as.I.impl.F => constants.%T.as_type.as.I.impl.F.b36
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @B(constants.%I.facet.8ec) {
// CHECK:STDOUT:   %U.patt.loc9_10.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc9_10.1 => constants.%I.facet.8ec
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf(constants.%I.facet.8ec) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Self => constants.%I.facet.8ec
// CHECK:STDOUT:   %I.WithSelf.F.type => constants.%I.WithSelf.F.type.e10
// CHECK:STDOUT:   %I.WithSelf.F => constants.%I.WithSelf.F.425
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @T.as_type.as.I.impl.F(constants.%J.facet) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- require_specific_impl_definition_from_lookup_impl_witness_in_class_definition.carbon = $require_specific_impl_definition_from_lookup_impl_witness_in_class_definition
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %I.type: type = facet_type <@I> [concrete]
// CHECK:STDOUT:   %Self.185: %I.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %I.WithSelf.F.type.5fbf48.1: type = fn_type @I.WithSelf.F, @I.WithSelf(%Self.185) [symbolic]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %I.WithSelf.F.c321a2.1: %I.WithSelf.F.type.5fbf48.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %I.assoc_type: type = assoc_entity_type @I [concrete]
// CHECK:STDOUT:   %assoc0.c30: %I.assoc_type = assoc_entity element0, @I.WithSelf.%I.WithSelf.F.decl [concrete]
// CHECK:STDOUT:   %J.type: type = facet_type <@J> [concrete]
// CHECK:STDOUT:   %Self.823: %J.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.4a2: type = pattern_type %J.type [concrete]
// CHECK:STDOUT:   %T.patt.332: %pattern_type.4a2 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.823: %J.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.e20: type = facet_access_type %T.823 [symbolic]
// CHECK:STDOUT:   %.212: <witness> = impl_self_witness %T.823, @I [symbolic]
// CHECK:STDOUT:   %I.impl_witness.41b: <witness> = impl_witness @T.as_type.as.I.impl.%I.impl_witness_table, @T.as_type.as.I.impl(%T.823) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.type.bb5: type = fn_type @T.as_type.as.I.impl.F, @T.as_type.as.I.impl(%T.823) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.26f: %T.as_type.as.I.impl.F.type.bb5 = struct_value () [symbolic]
// CHECK:STDOUT:   %I.facet.458: %I.type = facet_value %T.as_type.e20, (%I.impl_witness.41b) [symbolic]
// CHECK:STDOUT:   %I.WithSelf.F.type.ddb: type = fn_type @I.WithSelf.F, @I.WithSelf(%I.facet.458) [symbolic]
// CHECK:STDOUT:   %I.WithSelf.F.390: %I.WithSelf.F.type.ddb = struct_value () [symbolic]
// CHECK:STDOUT:   %pattern_type.f4e: type = pattern_type %I.type [concrete]
// CHECK:STDOUT:   %U.patt: %pattern_type.f4e = symbolic_binding_pattern U, 0 [symbolic]
// CHECK:STDOUT:   %U: %I.type = symbolic_binding U, 0 [symbolic]
// CHECK:STDOUT:   %C.type: type = parameterized_class_name_type @C [concrete]
// CHECK:STDOUT:   %C.generic: %C.type = struct_value () [concrete]
// CHECK:STDOUT:   %C.c90131.1: type = class_type @C, @C(%U) [symbolic]
// CHECK:STDOUT:   %I.WithSelf.F.type.5fbf48.2: type = fn_type @I.WithSelf.F, @I.WithSelf(%U) [symbolic]
// CHECK:STDOUT:   %I.WithSelf.F.c321a2.2: %I.WithSelf.F.type.5fbf48.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %U.as_type: type = facet_access_type %U [symbolic]
// CHECK:STDOUT:   %I.lookup_impl_witness.4d740d.1: <witness> = lookup_impl_witness %U, @I [symbolic]
// CHECK:STDOUT:   %.deeb65.1: type = fn_type_with_self_type %I.WithSelf.F.type.5fbf48.2, %U [symbolic]
// CHECK:STDOUT:   %impl.elem0.7a6c06.1: %.deeb65.1 = impl_witness_access %I.lookup_impl_witness.4d740d.1, element0 [symbolic]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %T.patt.c58: %pattern_type.f4e = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.185: %I.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %UseI.type: type = fn_type @UseI [concrete]
// CHECK:STDOUT:   %UseI: %UseI.type = struct_value () [concrete]
// CHECK:STDOUT:   %C.c90131.2: type = class_type @C, @C(%T.185) [symbolic]
// CHECK:STDOUT:   %T.as_type.501: type = facet_access_type %T.185 [symbolic]
// CHECK:STDOUT:   %I.WithSelf.F.type.5fbf48.3: type = fn_type @I.WithSelf.F, @I.WithSelf(%T.185) [symbolic]
// CHECK:STDOUT:   %.deeb65.2: type = fn_type_with_self_type %I.WithSelf.F.type.5fbf48.3, %T.185 [symbolic]
// CHECK:STDOUT:   %I.lookup_impl_witness.4d740d.2: <witness> = lookup_impl_witness %T.185, @I [symbolic]
// CHECK:STDOUT:   %impl.elem0.7a6c06.2: %.deeb65.2 = impl_witness_access %I.lookup_impl_witness.4d740d.2, element0 [symbolic]
// CHECK:STDOUT:   %require_complete.f81: <witness> = require_complete_type %C.c90131.2 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.bee: <specific function> = specific_impl_function %impl.elem0.7a6c06.2, @I.WithSelf.F(%T.185) [symbolic]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %UseJ.type: type = fn_type @UseJ [concrete]
// CHECK:STDOUT:   %UseJ: %UseJ.type = struct_value () [concrete]
// CHECK:STDOUT:   %UseI.specific_fn.998: <specific function> = specific_function %UseI, @UseI(%I.facet.458) [symbolic]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %.b77: <witness> = impl_self_witness %D, @J [symbolic_self]
// CHECK:STDOUT:   %J.impl_witness: <witness> = impl_witness @D.as.J.impl.%J.impl_witness_table [concrete]
// CHECK:STDOUT:   %J.facet: %J.type = facet_value %D, (%J.impl_witness) [concrete]
// CHECK:STDOUT:   %Use.type: type = fn_type @Use [concrete]
// CHECK:STDOUT:   %Use: %Use.type = struct_value () [concrete]
// CHECK:STDOUT:   %UseJ.specific_fn: <specific function> = specific_function %UseJ, @UseJ(%J.facet) [concrete]
// CHECK:STDOUT:   %C.49e: type = class_type @C, @C(%I.facet.458) [symbolic]
// CHECK:STDOUT:   %require_complete.c4a: <witness> = require_complete_type %C.49e [symbolic]
// CHECK:STDOUT:   %.dd7: type = fn_type_with_self_type %I.WithSelf.F.type.ddb, %I.facet.458 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.specific_fn.e04: <specific function> = specific_function %T.as_type.as.I.impl.F.26f, @T.as_type.as.I.impl.F(%T.823) [symbolic]
// CHECK:STDOUT:   %.393: <witness> = impl_self_witness %D, @I [symbolic_self]
// CHECK:STDOUT:   %I.impl_witness.8dd: <witness> = impl_witness @T.as_type.as.I.impl.%I.impl_witness_table, @T.as_type.as.I.impl(%J.facet) [concrete]
// CHECK:STDOUT:   %I.facet.8ec: %I.type = facet_value %D, (%I.impl_witness.8dd) [concrete]
// CHECK:STDOUT:   %UseI.specific_fn.26d: <specific function> = specific_function %UseI, @UseI(%I.facet.8ec) [concrete]
// CHECK:STDOUT:   %C.656: type = class_type @C, @C(%I.facet.8ec) [concrete]
// CHECK:STDOUT:   %I.WithSelf.F.type.e10: type = fn_type @I.WithSelf.F, @I.WithSelf(%I.facet.8ec) [concrete]
// CHECK:STDOUT:   %.56d: type = fn_type_with_self_type %I.WithSelf.F.type.e10, %I.facet.8ec [concrete]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.type.653: type = fn_type @T.as_type.as.I.impl.F, @T.as_type.as.I.impl(%J.facet) [concrete]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.b36: %T.as_type.as.I.impl.F.type.653 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.specific_fn.5d5: <specific function> = specific_function %T.as_type.as.I.impl.F.b36, @T.as_type.as.I.impl.F(%J.facet) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .I = %I.decl
// CHECK:STDOUT:     .J = %J.decl
// CHECK:STDOUT:     .C = %C.decl
// CHECK:STDOUT:     .UseI = %UseI.decl
// CHECK:STDOUT:     .UseJ = %UseJ.decl
// CHECK:STDOUT:     .D = %D.decl
// CHECK:STDOUT:     .Use = %Use.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %I.decl: type = interface_decl @I [concrete = constants.%I.type] {} {}
// CHECK:STDOUT:   %J.decl: type = interface_decl @J [concrete = constants.%J.type] {} {}
// CHECK:STDOUT:   impl_decl @T.as_type.as.I.impl [concrete] {
// CHECK:STDOUT:     %T.patt.loc7_21.1: %pattern_type.4a2 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc7_21.2 (constants.%T.patt.332)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %T.ref: %J.type = name_ref T, %T.loc7_21.2 [symbolic = %T.loc7_21.1 (constants.%T.823)]
// CHECK:STDOUT:     %T.as_type.loc7_26.2: type = facet_access_type %T.ref [symbolic = %T.as_type.loc7_26.1 (constants.%T.as_type.e20)]
// CHECK:STDOUT:     %.loc7_26: type = converted %T.ref, %T.as_type.loc7_26.2 [symbolic = %T.as_type.loc7_26.1 (constants.%T.as_type.e20)]
// CHECK:STDOUT:     %I.ref: type = name_ref I, file.%I.decl [concrete = constants.%I.type]
// CHECK:STDOUT:     %.loc7_23: type = splice_block %J.ref [concrete = constants.%J.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %J.ref: type = name_ref J, file.%J.decl [concrete = constants.%J.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc7_21.2: %J.type = symbolic_binding T, 0 [symbolic = %T.loc7_21.1 (constants.%T.823)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc7: <witness> = impl_self_witness @T.as_type.as.I.impl.%.loc7_26, @I [symbolic = @T.as_type.as.I.impl.%.loc7_33 (constants.%.212)]
// CHECK:STDOUT:   %C.decl: %C.type = class_decl @C [concrete = constants.%C.generic] {
// CHECK:STDOUT:     %U.patt.loc9_10.1: %pattern_type.f4e = symbolic_binding_pattern U, 0 [symbolic = %U.patt.loc9_10.2 (constants.%U.patt)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc9: type = splice_block %I.ref [concrete = constants.%I.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %I.ref: type = name_ref I, file.%I.decl [concrete = constants.%I.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %U.loc9_10.2: %I.type = symbolic_binding U, 0 [symbolic = %U.loc9_10.1 (constants.%U)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %UseI.decl: %UseI.type = fn_decl @UseI [concrete = constants.%UseI] {
// CHECK:STDOUT:     %T.patt.loc14_18.1: %pattern_type.f4e = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc14_18.2 (constants.%T.patt.c58)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc14_20: type = splice_block %I.ref [concrete = constants.%I.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %I.ref: type = name_ref I, file.%I.decl [concrete = constants.%I.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc14_18.2: %I.type = symbolic_binding T, 0 [symbolic = %T.loc14_18.1 (constants.%T.185)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %UseJ.decl: %UseJ.type = fn_decl @UseJ [concrete = constants.%UseJ] {
// CHECK:STDOUT:     %T.patt.loc15_18.1: %pattern_type.4a2 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc15_18.2 (constants.%T.patt.332)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc15_20: type = splice_block %J.ref [concrete = constants.%J.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %J.ref: type = name_ref J, file.%J.decl [concrete = constants.%J.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc15_18.2: %J.type = symbolic_binding T, 0 [symbolic = %T.loc15_18.1 (constants.%T.823)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %D.decl: type = class_decl @D [concrete = constants.%D] {} {}
// CHECK:STDOUT:   impl_decl @D.as.J.impl [concrete] {} {
// CHECK:STDOUT:     %D.ref: type = name_ref D, file.%D.decl [concrete = constants.%D]
// CHECK:STDOUT:     %J.ref: type = name_ref J, file.%J.decl [concrete = constants.%J.type]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc18: <witness> = impl_self_witness @D.as.J.impl.%D.ref, @J [symbolic_self = constants.%.b77]
// CHECK:STDOUT:   %Use.decl: %Use.type = fn_decl @Use [concrete = constants.%Use] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: interface @I {
// CHECK:STDOUT:   %Self: %I.type = symbolic_binding Self, 0 [symbolic = constants.%Self.185]
// CHECK:STDOUT:   %I.WithSelf.decl = interface_with_self_decl @I [concrete]
// CHECK:STDOUT:
// CHECK:STDOUT: !with Self:
// CHECK:STDOUT:   %I.WithSelf.F.decl: @I.WithSelf.%I.WithSelf.F.type (%I.WithSelf.F.type.5fbf48.1) = fn_decl @I.WithSelf.F [symbolic = @I.WithSelf.%I.WithSelf.F (constants.%I.WithSelf.F.c321a2.1)] {} {}
// CHECK:STDOUT:   %assoc0: %I.assoc_type = assoc_entity element0, %I.WithSelf.F.decl [concrete = constants.%assoc0.c30]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = %Self
// CHECK:STDOUT:   .F = @I.WithSelf.%assoc0
// CHECK:STDOUT:   witness = (@I.WithSelf.%I.WithSelf.F.decl)
// CHECK:STDOUT:
// CHECK:STDOUT: !requires:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: interface @J {
// CHECK:STDOUT:   %Self: %J.type = symbolic_binding Self, 0 [symbolic = constants.%Self.823]
// CHECK:STDOUT:   %J.WithSelf.decl = interface_with_self_decl @J [concrete]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = %Self
// CHECK:STDOUT:   witness = ()
// CHECK:STDOUT:
// CHECK:STDOUT: !requires:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic final impl @T.as_type.as.I.impl(%T.loc7_21.2: %J.type) {
// CHECK:STDOUT:   %T.patt.loc7_21.2: %pattern_type.4a2 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc7_21.2 (constants.%T.patt.332)]
// CHECK:STDOUT:   %T.loc7_21.1: %J.type = symbolic_binding T, 0 [symbolic = %T.loc7_21.1 (constants.%T.823)]
// CHECK:STDOUT:   %T.as_type.loc7_26.1: type = facet_access_type %T.loc7_21.1 [symbolic = %T.as_type.loc7_26.1 (constants.%T.as_type.e20)]
// CHECK:STDOUT:   %.loc7_33: <witness> = impl_self_witness %T.loc7_21.1, @I [symbolic = %.loc7_33 (constants.%.212)]
// CHECK:STDOUT:   %I.impl_witness.loc7_33.2: <witness> = impl_witness %I.impl_witness_table, @T.as_type.as.I.impl(%T.loc7_21.1) [symbolic = %I.impl_witness.loc7_33.2 (constants.%I.impl_witness.41b)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.type: type = fn_type @T.as_type.as.I.impl.F, @T.as_type.as.I.impl(%T.loc7_21.1) [symbolic = %T.as_type.as.I.impl.F.type (constants.%T.as_type.as.I.impl.F.type.bb5)]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F: @T.as_type.as.I.impl.%T.as_type.as.I.impl.F.type (%T.as_type.as.I.impl.F.type.bb5) = struct_value () [symbolic = %T.as_type.as.I.impl.F (constants.%T.as_type.as.I.impl.F.26f)]
// CHECK:STDOUT:
// CHECK:STDOUT:   final impl: %.loc7_26 as %I.ref {
// CHECK:STDOUT:     %T.as_type.as.I.impl.F.decl: @T.as_type.as.I.impl.%T.as_type.as.I.impl.F.type (%T.as_type.as.I.impl.F.type.bb5) = fn_decl @T.as_type.as.I.impl.F [symbolic = @T.as_type.as.I.impl.%T.as_type.as.I.impl.F (constants.%T.as_type.as.I.impl.F.26f)] {} {}
// CHECK:STDOUT:     %I.impl_witness_table = impl_witness_table (%T.as_type.as.I.impl.F.decl), @T.as_type.as.I.impl [concrete]
// CHECK:STDOUT:     %I.impl_witness.loc7_33.1: <witness> = impl_witness %I.impl_witness_table, @T.as_type.as.I.impl(constants.%T.823) [symbolic = %I.impl_witness.loc7_33.2 (constants.%I.impl_witness.41b)]
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .F = %T.as_type.as.I.impl.F.decl
// CHECK:STDOUT:     extend %I.ref
// CHECK:STDOUT:     witness = %I.impl_witness.loc7_33.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @D.as.J.impl: %D.ref as %J.ref {
// CHECK:STDOUT:   %J.impl_witness_table = impl_witness_table (), @D.as.J.impl [concrete]
// CHECK:STDOUT:   %J.impl_witness: <witness> = impl_witness %J.impl_witness_table [concrete = constants.%J.impl_witness]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   extend %J.ref
// CHECK:STDOUT:   witness = %J.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @C(%U.loc9_10.2: %I.type) {
// CHECK:STDOUT:   %U.patt.loc9_10.2: %pattern_type.f4e = symbolic_binding_pattern U, 0 [symbolic = %U.patt.loc9_10.2 (constants.%U.patt)]
// CHECK:STDOUT:   %U.loc9_10.1: %I.type = symbolic_binding U, 0 [symbolic = %U.loc9_10.1 (constants.%U)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %U.as_type.loc11_15.2: type = facet_access_type %U.loc9_10.1 [symbolic = %U.as_type.loc11_15.2 (constants.%U.as_type)]
// CHECK:STDOUT:   %I.WithSelf.F.type: type = fn_type @I.WithSelf.F, @I.WithSelf(%U.loc9_10.1) [symbolic = %I.WithSelf.F.type (constants.%I.WithSelf.F.type.5fbf48.2)]
// CHECK:STDOUT:   %.loc11_15.2: type = fn_type_with_self_type %I.WithSelf.F.type, %U.loc9_10.1 [symbolic = %.loc11_15.2 (constants.%.deeb65.1)]
// CHECK:STDOUT:   %I.lookup_impl_witness: <witness> = lookup_impl_witness %U.loc9_10.1, @I [symbolic = %I.lookup_impl_witness (constants.%I.lookup_impl_witness.4d740d.1)]
// CHECK:STDOUT:   %impl.elem0.loc11_15.2: @C.%.loc11_15.2 (%.deeb65.1) = impl_witness_access %I.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc11_15.2 (constants.%impl.elem0.7a6c06.1)]
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     %.loc11_14: %I.type = specific_constant %U.loc9_10.2, @C(constants.%U) [symbolic = %U.loc9_10.1 (constants.%U)]
// CHECK:STDOUT:     %U.ref: %I.type = name_ref U, %.loc11_14 [symbolic = %U.loc9_10.1 (constants.%U)]
// CHECK:STDOUT:     %U.as_type.loc11_15.1: type = facet_access_type %U.ref [symbolic = %U.as_type.loc11_15.2 (constants.%U.as_type)]
// CHECK:STDOUT:     %.loc11_15.1: type = converted %U.ref, %U.as_type.loc11_15.1 [symbolic = %U.as_type.loc11_15.2 (constants.%U.as_type)]
// CHECK:STDOUT:     %F.ref: %I.assoc_type = name_ref F, @I.WithSelf.%assoc0 [concrete = constants.%assoc0.c30]
// CHECK:STDOUT:     %impl.elem0.loc11_15.1: @C.%.loc11_15.2 (%.deeb65.1) = impl_witness_access constants.%I.lookup_impl_witness.4d740d.1, element0 [symbolic = %impl.elem0.loc11_15.2 (constants.%impl.elem0.7a6c06.1)]
// CHECK:STDOUT:     %C1: @C.%.loc11_15.2 (%.deeb65.1) = alias_binding C1, %impl.elem0.loc11_15.1 [symbolic = %impl.elem0.loc11_15.2 (constants.%impl.elem0.7a6c06.1)]
// CHECK:STDOUT:     %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type.357]
// CHECK:STDOUT:     complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%C.c90131.1
// CHECK:STDOUT:     .U = <poisoned>
// CHECK:STDOUT:     .C1 = %C1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @D {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type.357]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%D
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @I.WithSelf.F(@I.%Self: %I.type) {
// CHECK:STDOUT:   fn();
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @T.as_type.as.I.impl.F(@T.as_type.as.I.impl.%T.loc7_21.2: %J.type) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @UseI(%T.loc14_18.2: %I.type) {
// CHECK:STDOUT:   %T.patt.loc14_18.2: %pattern_type.f4e = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc14_18.2 (constants.%T.patt.c58)]
// CHECK:STDOUT:   %T.loc14_18.1: %I.type = symbolic_binding T, 0 [symbolic = %T.loc14_18.1 (constants.%T.185)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %C.loc14_28.2: type = class_type @C, @C(%T.loc14_18.1) [symbolic = %C.loc14_28.2 (constants.%C.c90131.2)]
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %C.loc14_28.2 [symbolic = %require_complete (constants.%require_complete.f81)]
// CHECK:STDOUT:   %I.WithSelf.F.type: type = fn_type @I.WithSelf.F, @I.WithSelf(%T.loc14_18.1) [symbolic = %I.WithSelf.F.type (constants.%I.WithSelf.F.type.5fbf48.3)]
// CHECK:STDOUT:   %.loc14_29.2: type = fn_type_with_self_type %I.WithSelf.F.type, %T.loc14_18.1 [symbolic = %.loc14_29.2 (constants.%.deeb65.2)]
// CHECK:STDOUT:   %I.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc14_18.1, @I [symbolic = %I.lookup_impl_witness (constants.%I.lookup_impl_witness.4d740d.2)]
// CHECK:STDOUT:   %impl.elem0: @UseI.%.loc14_29.2 (%.deeb65.2) = impl_witness_access %I.lookup_impl_witness, element0 [symbolic = %impl.elem0 (constants.%impl.elem0.7a6c06.2)]
// CHECK:STDOUT:   %specific_impl_fn.loc14_29.2: <specific function> = specific_impl_function %impl.elem0, @I.WithSelf.F(%T.loc14_18.1) [symbolic = %specific_impl_fn.loc14_29.2 (constants.%specific_impl_fn.bee)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %C.ref: %C.type = name_ref C, file.%C.decl [concrete = constants.%C.generic]
// CHECK:STDOUT:     %T.ref: %I.type = name_ref T, %T.loc14_18.2 [symbolic = %T.loc14_18.1 (constants.%T.185)]
// CHECK:STDOUT:     %C.loc14_28.1: type = class_type @C, @C(constants.%T.185) [symbolic = %C.loc14_28.2 (constants.%C.c90131.2)]
// CHECK:STDOUT:     %.loc14_29.1: @UseI.%.loc14_29.2 (%.deeb65.2) = specific_constant @C.%C1, @C(constants.%T.185) [symbolic = %impl.elem0 (constants.%impl.elem0.7a6c06.2)]
// CHECK:STDOUT:     %C1.ref: @UseI.%.loc14_29.2 (%.deeb65.2) = name_ref C1, %.loc14_29.1 [symbolic = %impl.elem0 (constants.%impl.elem0.7a6c06.2)]
// CHECK:STDOUT:     %specific_impl_fn.loc14_29.1: <specific function> = specific_impl_function %C1.ref, @I.WithSelf.F(constants.%T.185) [symbolic = %specific_impl_fn.loc14_29.2 (constants.%specific_impl_fn.bee)]
// CHECK:STDOUT:     %I.WithSelf.F.call: init %empty_tuple.type = call %specific_impl_fn.loc14_29.1()
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @UseJ(%T.loc15_18.2: %J.type) {
// CHECK:STDOUT:   %T.patt.loc15_18.2: %pattern_type.4a2 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc15_18.2 (constants.%T.patt.332)]
// CHECK:STDOUT:   %T.loc15_18.1: %J.type = symbolic_binding T, 0 [symbolic = %T.loc15_18.1 (constants.%T.823)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.loc15_31.2: type = facet_access_type %T.loc15_18.1 [symbolic = %T.as_type.loc15_31.2 (constants.%T.as_type.e20)]
// CHECK:STDOUT:   %I.impl_witness: <witness> = impl_witness @T.as_type.as.I.impl.%I.impl_witness_table, @T.as_type.as.I.impl(%T.loc15_18.1) [symbolic = %I.impl_witness (constants.%I.impl_witness.41b)]
// CHECK:STDOUT:   %I.facet.loc15_31.2: %I.type = facet_value %T.as_type.loc15_31.2, (%I.impl_witness) [symbolic = %I.facet.loc15_31.2 (constants.%I.facet.458)]
// CHECK:STDOUT:   %UseI.specific_fn.loc15_25.2: <specific function> = specific_function constants.%UseI, @UseI(%I.facet.loc15_31.2) [symbolic = %UseI.specific_fn.loc15_25.2 (constants.%UseI.specific_fn.998)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %UseI.ref: %UseI.type = name_ref UseI, file.%UseI.decl [concrete = constants.%UseI]
// CHECK:STDOUT:     %T.ref: %J.type = name_ref T, %T.loc15_18.2 [symbolic = %T.loc15_18.1 (constants.%T.823)]
// CHECK:STDOUT:     %T.as_type.loc15_31.1: type = facet_access_type %T.ref [symbolic = %T.as_type.loc15_31.2 (constants.%T.as_type.e20)]
// CHECK:STDOUT:     %I.facet.loc15_31.1: %I.type = facet_value %T.as_type.loc15_31.1, (constants.%I.impl_witness.41b) [symbolic = %I.facet.loc15_31.2 (constants.%I.facet.458)]
// CHECK:STDOUT:     %.loc15_31: %I.type = converted %T.ref, %I.facet.loc15_31.1 [symbolic = %I.facet.loc15_31.2 (constants.%I.facet.458)]
// CHECK:STDOUT:     %UseI.specific_fn.loc15_25.1: <specific function> = specific_function %UseI.ref, @UseI(constants.%I.facet.458) [symbolic = %UseI.specific_fn.loc15_25.2 (constants.%UseI.specific_fn.998)]
// CHECK:STDOUT:     %UseI.call: init %empty_tuple.type = call %UseI.specific_fn.loc15_25.1()
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Use() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %UseJ.ref: %UseJ.type = name_ref UseJ, file.%UseJ.decl [concrete = constants.%UseJ]
// CHECK:STDOUT:   %D.ref: type = name_ref D, file.%D.decl [concrete = constants.%D]
// CHECK:STDOUT:   %J.facet: %J.type = facet_value %D.ref, (constants.%J.impl_witness) [concrete = constants.%J.facet]
// CHECK:STDOUT:   %.loc20: %J.type = converted %D.ref, %J.facet [concrete = constants.%J.facet]
// CHECK:STDOUT:   %UseJ.specific_fn: <specific function> = specific_function %UseJ.ref, @UseJ(constants.%J.facet) [concrete = constants.%UseJ.specific_fn]
// CHECK:STDOUT:   %UseJ.call: init %empty_tuple.type = call %UseJ.specific_fn()
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf(constants.%Self.185) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Self => constants.%Self.185
// CHECK:STDOUT:   %I.WithSelf.F.type => constants.%I.WithSelf.F.type.5fbf48.1
// CHECK:STDOUT:   %I.WithSelf.F => constants.%I.WithSelf.F.c321a2.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf.F(constants.%Self.185) {}
// CHECK:STDOUT:
// CHECK:STDOUT: specific @J.WithSelf(constants.%Self.823) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @T.as_type.as.I.impl(constants.%T.823) {
// CHECK:STDOUT:   %T.patt.loc7_21.2 => constants.%T.patt.332
// CHECK:STDOUT:   %T.loc7_21.1 => constants.%T.823
// CHECK:STDOUT:   %T.as_type.loc7_26.1 => constants.%T.as_type.e20
// CHECK:STDOUT:   %.loc7_33 => constants.%.212
// CHECK:STDOUT:   %I.impl_witness.loc7_33.2 => constants.%I.impl_witness.41b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.type => constants.%T.as_type.as.I.impl.F.type.bb5
// CHECK:STDOUT:   %T.as_type.as.I.impl.F => constants.%T.as_type.as.I.impl.F.26f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @T.as_type.as.I.impl.F(constants.%T.823) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf(constants.%I.facet.458) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Self => constants.%I.facet.458
// CHECK:STDOUT:   %I.WithSelf.F.type => constants.%I.WithSelf.F.type.ddb
// CHECK:STDOUT:   %I.WithSelf.F => constants.%I.WithSelf.F.390
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf.F(constants.%I.facet.458) {}
// CHECK:STDOUT:
// CHECK:STDOUT: specific @C(constants.%U) {
// CHECK:STDOUT:   %U.patt.loc9_10.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc9_10.1 => constants.%U
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf(constants.%U) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Self => constants.%U
// CHECK:STDOUT:   %I.WithSelf.F.type => constants.%I.WithSelf.F.type.5fbf48.2
// CHECK:STDOUT:   %I.WithSelf.F => constants.%I.WithSelf.F.c321a2.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @UseI(constants.%T.185) {
// CHECK:STDOUT:   %T.patt.loc14_18.2 => constants.%T.patt.c58
// CHECK:STDOUT:   %T.loc14_18.1 => constants.%T.185
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @C(constants.%T.185) {
// CHECK:STDOUT:   %U.patt.loc9_10.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc9_10.1 => constants.%T.185
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %U.as_type.loc11_15.2 => constants.%T.as_type.501
// CHECK:STDOUT:   %I.WithSelf.F.type => constants.%I.WithSelf.F.type.5fbf48.3
// CHECK:STDOUT:   %.loc11_15.2 => constants.%.deeb65.2
// CHECK:STDOUT:   %I.lookup_impl_witness => constants.%I.lookup_impl_witness.4d740d.2
// CHECK:STDOUT:   %impl.elem0.loc11_15.2 => constants.%impl.elem0.7a6c06.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf(constants.%T.185) {}
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf.F(constants.%T.185) {}
// CHECK:STDOUT:
// CHECK:STDOUT: specific @UseJ(constants.%T.823) {
// CHECK:STDOUT:   %T.patt.loc15_18.2 => constants.%T.patt.332
// CHECK:STDOUT:   %T.loc15_18.1 => constants.%T.823
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @UseI(constants.%I.facet.458) {
// CHECK:STDOUT:   %T.patt.loc14_18.2 => constants.%T.patt.c58
// CHECK:STDOUT:   %T.loc14_18.1 => constants.%I.facet.458
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %C.loc14_28.2 => constants.%C.49e
// CHECK:STDOUT:   %require_complete => constants.%require_complete.c4a
// CHECK:STDOUT:   %I.WithSelf.F.type => constants.%I.WithSelf.F.type.ddb
// CHECK:STDOUT:   %.loc14_29.2 => constants.%.dd7
// CHECK:STDOUT:   %I.lookup_impl_witness => constants.%I.impl_witness.41b
// CHECK:STDOUT:   %impl.elem0 => constants.%T.as_type.as.I.impl.F.26f
// CHECK:STDOUT:   %specific_impl_fn.loc14_29.2 => constants.%T.as_type.as.I.impl.F.specific_fn.e04
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @J.WithSelf(constants.%J.facet) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @UseJ(constants.%J.facet) {
// CHECK:STDOUT:   %T.patt.loc15_18.2 => constants.%T.patt.332
// CHECK:STDOUT:   %T.loc15_18.1 => constants.%J.facet
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.loc15_31.2 => constants.%D
// CHECK:STDOUT:   %I.impl_witness => constants.%I.impl_witness.8dd
// CHECK:STDOUT:   %I.facet.loc15_31.2 => constants.%I.facet.8ec
// CHECK:STDOUT:   %UseI.specific_fn.loc15_25.2 => constants.%UseI.specific_fn.26d
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @C(constants.%I.facet.458) {
// CHECK:STDOUT:   %U.patt.loc9_10.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc9_10.1 => constants.%I.facet.458
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @T.as_type.as.I.impl(constants.%J.facet) {
// CHECK:STDOUT:   %T.patt.loc7_21.2 => constants.%T.patt.332
// CHECK:STDOUT:   %T.loc7_21.1 => constants.%J.facet
// CHECK:STDOUT:   %T.as_type.loc7_26.1 => constants.%D
// CHECK:STDOUT:   %.loc7_33 => constants.%.393
// CHECK:STDOUT:   %I.impl_witness.loc7_33.2 => constants.%I.impl_witness.8dd
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.type => constants.%T.as_type.as.I.impl.F.type.653
// CHECK:STDOUT:   %T.as_type.as.I.impl.F => constants.%T.as_type.as.I.impl.F.b36
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @UseI(constants.%I.facet.8ec) {
// CHECK:STDOUT:   %T.patt.loc14_18.2 => constants.%T.patt.c58
// CHECK:STDOUT:   %T.loc14_18.1 => constants.%I.facet.8ec
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %C.loc14_28.2 => constants.%C.656
// CHECK:STDOUT:   %require_complete => constants.%complete_type.357
// CHECK:STDOUT:   %I.WithSelf.F.type => constants.%I.WithSelf.F.type.e10
// CHECK:STDOUT:   %.loc14_29.2 => constants.%.56d
// CHECK:STDOUT:   %I.lookup_impl_witness => constants.%I.impl_witness.8dd
// CHECK:STDOUT:   %impl.elem0 => constants.%T.as_type.as.I.impl.F.b36
// CHECK:STDOUT:   %specific_impl_fn.loc14_29.2 => constants.%T.as_type.as.I.impl.F.specific_fn.5d5
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @C(constants.%I.facet.8ec) {
// CHECK:STDOUT:   %U.patt.loc9_10.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc9_10.1 => constants.%I.facet.8ec
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %U.as_type.loc11_15.2 => constants.%D
// CHECK:STDOUT:   %I.WithSelf.F.type => constants.%I.WithSelf.F.type.e10
// CHECK:STDOUT:   %.loc11_15.2 => constants.%.56d
// CHECK:STDOUT:   %I.lookup_impl_witness => constants.%I.impl_witness.8dd
// CHECK:STDOUT:   %impl.elem0.loc11_15.2 => constants.%T.as_type.as.I.impl.F.b36
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf(constants.%I.facet.8ec) {}
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf.F(constants.%I.facet.8ec) {}
// CHECK:STDOUT:
// CHECK:STDOUT: specific @T.as_type.as.I.impl.F(constants.%J.facet) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- require_specific_impl_definition_through_specific_instantiation.carbon = $require_specific_impl_definition_through_specific_instantiation
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %L.type: type = facet_type <@L> [concrete]
// CHECK:STDOUT:   %Self.c2f: %L.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %L.assoc_type: type = assoc_entity_type @L [concrete]
// CHECK:STDOUT:   %assoc0.069: %L.assoc_type = assoc_entity element0, @L.WithSelf.%L1 [concrete]
// CHECK:STDOUT:   %M.type: type = facet_type <@M> [concrete]
// CHECK:STDOUT:   %Self.0e6: %M.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %.Self.frozen.e58: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.c61: type = pattern_type %M.type [concrete]
// CHECK:STDOUT:   %T.patt.fa2: %pattern_type.c61 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.0e6: %M.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.8e8: type = facet_access_type %T.0e6 [symbolic]
// CHECK:STDOUT:   %.Self.frozen.073: %L.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %.Self.frozen.as_type.de1: type = facet_access_type %.Self.frozen.073 [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.553: type = rewrite_target %.Self.frozen.073, @L, element0 [symbolic_self]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %.Self.8b5: %L.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %rewrite.elem0.8ff: type = rewrite_target %.Self.8b5, @L, element0 [symbolic_self]
// CHECK:STDOUT:   %L_where.type.475: type = facet_type <@L where %rewrite.elem0.8ff = %empty_tuple.type> [concrete]
// CHECK:STDOUT:   %.72d: <witness> = impl_self_witness %T.0e6, @L [symbolic]
// CHECK:STDOUT:   %L.impl_witness.b75: <witness> = impl_witness @T.as_type.as.L.impl.%L.impl_witness_table, @T.as_type.as.L.impl(%T.0e6) [symbolic]
// CHECK:STDOUT:   %L.facet.0ba: %L.type = facet_value %T.as_type.8e8, (%L.impl_witness.b75) [symbolic]
// CHECK:STDOUT:   %Y.type: type = facet_type <@Y> [concrete]
// CHECK:STDOUT:   %Self.d08: %Y.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %Y.assoc_type: type = assoc_entity_type @Y [concrete]
// CHECK:STDOUT:   %assoc0.289: %Y.assoc_type = assoc_entity element0, @Y.WithSelf.%Y1 [concrete]
// CHECK:STDOUT:   %pattern_type.edb: type = pattern_type %Y.type [concrete]
// CHECK:STDOUT:   %U.patt: %pattern_type.edb = symbolic_binding_pattern U, 0 [symbolic]
// CHECK:STDOUT:   %U: %Y.type = symbolic_binding U, 0 [symbolic]
// CHECK:STDOUT:   %C.type: type = parameterized_class_name_type @C [concrete]
// CHECK:STDOUT:   %C.generic: %C.type = struct_value () [concrete]
// CHECK:STDOUT:   %C.94d: type = class_type @C, @C(%U) [symbolic]
// CHECK:STDOUT:   %U.as_type: type = facet_access_type %U [symbolic]
// CHECK:STDOUT:   %Y.lookup_impl_witness.234: <witness> = lookup_impl_witness %U, @Y [symbolic]
// CHECK:STDOUT:   %impl.elem0.be1: %L.type = impl_witness_access %Y.lookup_impl_witness.234, element0 [symbolic]
// CHECK:STDOUT:   %as_type.804: type = facet_access_type %impl.elem0.be1 [symbolic]
// CHECK:STDOUT:   %L.lookup_impl_witness: <witness> = lookup_impl_witness %impl.elem0.be1, @L [symbolic]
// CHECK:STDOUT:   %impl.elem0.7b3: type = impl_witness_access %L.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %.Self.frozen.645: %Y.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %.Self.frozen.as_type.4aa: type = facet_access_type %.Self.frozen.645 [symbolic_self]
// CHECK:STDOUT:   %Y.lookup_impl_witness.2fb: <witness> = lookup_impl_witness %.Self.frozen.645, @Y [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.023: %L.type = impl_witness_access %Y.lookup_impl_witness.2fb, element0 [symbolic_self]
// CHECK:STDOUT:   %as_type.d77: type = facet_access_type %impl.elem0.023 [symbolic_self]
// CHECK:STDOUT:   %.Self.fac: %Y.type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %Y.lookup_impl_witness.be3: <witness> = lookup_impl_witness %.Self.fac, @Y [symbolic_self]
// CHECK:STDOUT:   %impl.elem0.647: %L.type = impl_witness_access %Y.lookup_impl_witness.be3, element0 [symbolic_self]
// CHECK:STDOUT:   %as_type.704: type = facet_access_type %impl.elem0.647 [symbolic_self]
// CHECK:STDOUT:   %Y_where.type.d60: type = facet_type <@Y where %impl.elem0.647 impls @M> [concrete]
// CHECK:STDOUT:   %pattern_type.4d1: type = pattern_type %Y_where.type.d60 [concrete]
// CHECK:STDOUT:   %T.patt.d78: %pattern_type.4d1 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.334: %Y_where.type.d60 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.8a6: type = facet_access_type %T.334 [symbolic]
// CHECK:STDOUT:   %Y.lookup_impl_witness.29e: <witness> = lookup_impl_witness %T.334, @Y [symbolic]
// CHECK:STDOUT:   %impl.elem0.27d: %L.type = impl_witness_access %Y.lookup_impl_witness.29e, element0 [symbolic]
// CHECK:STDOUT:   %Y.facet.c87: %Y.type = facet_value %T.as_type.8a6, (%Y.lookup_impl_witness.29e) [symbolic]
// CHECK:STDOUT:   %C.141: type = class_type @C, @C(%Y.facet.c87) [symbolic]
// CHECK:STDOUT:   %as_type.2df: type = facet_access_type %impl.elem0.27d [symbolic]
// CHECK:STDOUT:   %M.lookup_impl_witness.241: <witness> = lookup_impl_witness %impl.elem0.27d, @M [symbolic]
// CHECK:STDOUT:   %M.facet: %M.type = facet_value %as_type.2df, (%M.lookup_impl_witness.241) [symbolic]
// CHECK:STDOUT:   %.3aa: <witness> = impl_self_witness %impl.elem0.27d, @L [symbolic]
// CHECK:STDOUT:   %L.impl_witness.bb8: <witness> = impl_witness @T.as_type.as.L.impl.%L.impl_witness_table, @T.as_type.as.L.impl(%M.facet) [symbolic]
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %C.141 [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .L = %L.decl
// CHECK:STDOUT:     .M = %M.decl
// CHECK:STDOUT:     .Y = %Y.decl
// CHECK:STDOUT:     .C = %C.decl
// CHECK:STDOUT:     .F = %F.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %L.decl: type = interface_decl @L [concrete = constants.%L.type] {} {}
// CHECK:STDOUT:   %M.decl: type = interface_decl @M [concrete = constants.%M.type] {} {}
// CHECK:STDOUT:   impl_decl @T.as_type.as.L.impl [concrete] {
// CHECK:STDOUT:     %T.patt.loc6_21.1: %pattern_type.c61 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc6_21.2 (constants.%T.patt.fa2)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %T.ref: %M.type = name_ref T, %T.loc6_21.1 [symbolic = %T.loc6_21.2 (constants.%T.0e6)]
// CHECK:STDOUT:     %T.as_type.loc6_26.1: type = facet_access_type %T.ref [symbolic = %T.as_type.loc6_26.2 (constants.%T.as_type.8e8)]
// CHECK:STDOUT:     %.loc6_26: type = converted %T.ref, %T.as_type.loc6_26.1 [symbolic = %T.as_type.loc6_26.2 (constants.%T.as_type.8e8)]
// CHECK:STDOUT:     %L.ref: type = name_ref L, file.%L.decl [concrete = constants.%L.type]
// CHECK:STDOUT:     %.Self.frozen.loc6_33: %L.type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.073]
// CHECK:STDOUT:     %base_facet_type = requirement_base_facet_type %L.ref [concrete]
// CHECK:STDOUT:     %.Self.ref: %L.type = name_ref .Self, %.Self.frozen.loc6_33 [symbolic_self = constants.%.Self.frozen.073]
// CHECK:STDOUT:     %.Self.as_type: type = facet_access_type %.Self.ref [symbolic_self = constants.%.Self.frozen.as_type.de1]
// CHECK:STDOUT:     %.loc6_39: type = converted %.Self.ref, %.Self.as_type [symbolic_self = constants.%.Self.frozen.as_type.de1]
// CHECK:STDOUT:     %L1.ref: %L.assoc_type = name_ref L1, @L1.%assoc0 [concrete = constants.%assoc0.069]
// CHECK:STDOUT:     %rewrite.elem0.loc6_39.1: type = rewrite_target constants.%.Self.frozen.073, @L, element0 [symbolic_self = constants.%rewrite.elem0.553]
// CHECK:STDOUT:     %.loc6_46.1: %empty_tuple.type = tuple_literal () [concrete = constants.%empty_tuple]
// CHECK:STDOUT:     %.loc6_46.2: type = converted %.loc6_46.1, constants.%empty_tuple.type [concrete = constants.%empty_tuple.type]
// CHECK:STDOUT:     %rewrite.loc6_43.1 = requirement_rewrite %rewrite.elem0.loc6_39.1, %.loc6_46.2 [concrete]
// CHECK:STDOUT:     %rewrite.elem0.loc6_39.2: type = rewrite_target constants.%.Self.8b5, @L, element0 [symbolic_self = constants.%rewrite.elem0.8ff]
// CHECK:STDOUT:     %rewrite.loc6_43.2 = requirement_rewrite %rewrite.elem0.loc6_39.2, %.loc6_46.2 [concrete]
// CHECK:STDOUT:     %.loc6_33: type = where_expr [concrete = constants.%L_where.type.475] {
// CHECK:STDOUT:       %base_facet_type = requirement_base_facet_type %L.ref [concrete]
// CHECK:STDOUT:       %rewrite.loc6_43.2 = requirement_rewrite %rewrite.elem0.loc6_39.2, %.loc6_46.2 [concrete]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc6_23: type = splice_block %M.ref [concrete = constants.%M.type] {
// CHECK:STDOUT:       %.Self.frozen.loc6_21: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %M.ref: type = name_ref M, file.%M.decl [concrete = constants.%M.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc6_21.1: %M.type = symbolic_binding T, 0 [symbolic = %T.loc6_21.2 (constants.%T.0e6)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc6: <witness> = impl_self_witness @T.as_type.as.L.impl.%.loc6_26, @L [symbolic = @T.as_type.as.L.impl.%.loc6_48 (constants.%.72d)]
// CHECK:STDOUT:   %Y.decl: type = interface_decl @Y [concrete = constants.%Y.type] {} {}
// CHECK:STDOUT:   %C.decl: %C.type = class_decl @C [concrete = constants.%C.generic] {
// CHECK:STDOUT:     %U.patt.loc9_10.1: %pattern_type.edb = symbolic_binding_pattern U, 0 [symbolic = %U.patt.loc9_10.2 (constants.%U.patt)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc9: type = splice_block %Y.ref [concrete = constants.%Y.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %Y.ref: type = name_ref Y, file.%Y.decl [concrete = constants.%Y.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %U.loc9_10.2: %Y.type = symbolic_binding U, 0 [symbolic = %U.loc9_10.1 (constants.%U)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %T.patt.loc14_15.1: %pattern_type.4d1 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc14_15.2 (constants.%T.patt.d78)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc14_19.1: type = splice_block %.loc14_19.2 [concrete = constants.%Y_where.type.d60] {
// CHECK:STDOUT:       %.Self.frozen.loc14_15: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %Y.ref: type = name_ref Y, file.%Y.decl [concrete = constants.%Y.type]
// CHECK:STDOUT:       %.Self.frozen.loc14_19: %Y.type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.645]
// CHECK:STDOUT:       %base_facet_type = requirement_base_facet_type %Y.ref [concrete]
// CHECK:STDOUT:       %.Self.ref: %Y.type = name_ref .Self, %.Self.frozen.loc14_19 [symbolic_self = constants.%.Self.frozen.645]
// CHECK:STDOUT:       %.Self.as_type: type = facet_access_type %.Self.ref [symbolic_self = constants.%.Self.frozen.as_type.4aa]
// CHECK:STDOUT:       %.loc14_25.1: type = converted %.Self.ref, %.Self.as_type [symbolic_self = constants.%.Self.frozen.as_type.4aa]
// CHECK:STDOUT:       %Y1.ref: %Y.assoc_type = name_ref Y1, @Y1.%assoc0 [concrete = constants.%assoc0.289]
// CHECK:STDOUT:       %impl.elem0.loc14_25.1: %L.type = impl_witness_access constants.%Y.lookup_impl_witness.2fb, element0 [symbolic_self = constants.%impl.elem0.023]
// CHECK:STDOUT:       %M.ref: type = name_ref M, file.%M.decl [concrete = constants.%M.type]
// CHECK:STDOUT:       %as_type.loc14_25.1: type = facet_access_type %impl.elem0.loc14_25.1 [symbolic_self = constants.%as_type.d77]
// CHECK:STDOUT:       %.loc14_25.2: type = converted %impl.elem0.loc14_25.1, %as_type.loc14_25.1 [symbolic_self = constants.%as_type.d77]
// CHECK:STDOUT:       %impls.loc14_29.1 = requirement_impls %.loc14_25.2, %M.ref [concrete]
// CHECK:STDOUT:       %impl.elem0.loc14_25.2: %L.type = impl_witness_access constants.%Y.lookup_impl_witness.be3, element0 [symbolic_self = constants.%impl.elem0.647]
// CHECK:STDOUT:       %as_type.loc14_25.2: type = facet_access_type %impl.elem0.loc14_25.2 [symbolic_self = constants.%as_type.704]
// CHECK:STDOUT:       %.loc14_25.3: type = converted %impl.elem0.loc14_25.1, %as_type.loc14_25.2 [symbolic_self = constants.%as_type.704]
// CHECK:STDOUT:       %impls.loc14_29.2 = requirement_impls %.loc14_25.3, %M.ref [concrete]
// CHECK:STDOUT:       %.loc14_19.2: type = where_expr [concrete = constants.%Y_where.type.d60] {
// CHECK:STDOUT:         %base_facet_type = requirement_base_facet_type %Y.ref [concrete]
// CHECK:STDOUT:         %impls.loc14_29.2 = requirement_impls %.loc14_25.3, %M.ref [concrete]
// CHECK:STDOUT:       }
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc14_15.2: %Y_where.type.d60 = symbolic_binding T, 0 [symbolic = %T.loc14_15.1 (constants.%T.334)]
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: interface @L {
// CHECK:STDOUT:   %Self: %L.type = symbolic_binding Self, 0 [symbolic = constants.%Self.c2f]
// CHECK:STDOUT:   %L.WithSelf.decl = interface_with_self_decl @L [concrete]
// CHECK:STDOUT:
// CHECK:STDOUT: !with Self:
// CHECK:STDOUT:   %L1: type = assoc_const_decl @L1 [concrete] {
// CHECK:STDOUT:     %assoc0: %L.assoc_type = assoc_entity element0, @L.WithSelf.%L1 [concrete = constants.%assoc0.069]
// CHECK:STDOUT:   }
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = %Self
// CHECK:STDOUT:   .L1 = @L1.%assoc0
// CHECK:STDOUT:   witness = (@L.WithSelf.%L1)
// CHECK:STDOUT:
// CHECK:STDOUT: !requires:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: interface @M {
// CHECK:STDOUT:   %Self: %M.type = symbolic_binding Self, 0 [symbolic = constants.%Self.0e6]
// CHECK:STDOUT:   %M.WithSelf.decl = interface_with_self_decl @M [concrete]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = %Self
// CHECK:STDOUT:   witness = ()
// CHECK:STDOUT:
// CHECK:STDOUT: !requires:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: interface @Y {
// CHECK:STDOUT:   %Self: %Y.type = symbolic_binding Self, 0 [symbolic = constants.%Self.d08]
// CHECK:STDOUT:   %Y.WithSelf.decl = interface_with_self_decl @Y [concrete]
// CHECK:STDOUT:
// CHECK:STDOUT: !with Self:
// CHECK:STDOUT:   %Y1: %L.type = assoc_const_decl @Y1 [concrete] {
// CHECK:STDOUT:     %assoc0: %Y.assoc_type = assoc_entity element0, @Y.WithSelf.%Y1 [concrete = constants.%assoc0.289]
// CHECK:STDOUT:   }
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = %Self
// CHECK:STDOUT:   .L = <poisoned>
// CHECK:STDOUT:   .L = <poisoned>
// CHECK:STDOUT:   .Y1 = @Y1.%assoc0
// CHECK:STDOUT:   witness = (@Y.WithSelf.%Y1)
// CHECK:STDOUT:
// CHECK:STDOUT: !requires:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic final impl @T.as_type.as.L.impl(%T.loc6_21.1: %M.type) {
// CHECK:STDOUT:   %T.patt.loc6_21.2: %pattern_type.c61 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc6_21.2 (constants.%T.patt.fa2)]
// CHECK:STDOUT:   %T.loc6_21.2: %M.type = symbolic_binding T, 0 [symbolic = %T.loc6_21.2 (constants.%T.0e6)]
// CHECK:STDOUT:   %T.as_type.loc6_26.2: type = facet_access_type %T.loc6_21.2 [symbolic = %T.as_type.loc6_26.2 (constants.%T.as_type.8e8)]
// CHECK:STDOUT:   %.loc6_48: <witness> = impl_self_witness %T.loc6_21.2, @L [symbolic = %.loc6_48 (constants.%.72d)]
// CHECK:STDOUT:   %L.impl_witness.loc6_48.2: <witness> = impl_witness %L.impl_witness_table, @T.as_type.as.L.impl(%T.loc6_21.2) [symbolic = %L.impl_witness.loc6_48.2 (constants.%L.impl_witness.b75)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:
// CHECK:STDOUT:   final impl: %.loc6_26 as %L.ref {
// CHECK:STDOUT:     %L.impl_witness_table = impl_witness_table (%impl_witness_assoc_constant), @T.as_type.as.L.impl [concrete]
// CHECK:STDOUT:     %L.impl_witness.loc6_48.1: <witness> = impl_witness %L.impl_witness_table, @T.as_type.as.L.impl(constants.%T.0e6) [symbolic = %L.impl_witness.loc6_48.2 (constants.%L.impl_witness.b75)]
// CHECK:STDOUT:     %impl_witness_assoc_constant: type = impl_witness_assoc_constant constants.%empty_tuple.type [concrete = constants.%empty_tuple.type]
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     extend %L.ref
// CHECK:STDOUT:     witness = %L.impl_witness.loc6_48.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @C(%U.loc9_10.2: %Y.type) {
// CHECK:STDOUT:   %U.patt.loc9_10.2: %pattern_type.edb = symbolic_binding_pattern U, 0 [symbolic = %U.patt.loc9_10.2 (constants.%U.patt)]
// CHECK:STDOUT:   %U.loc9_10.1: %Y.type = symbolic_binding U, 0 [symbolic = %U.loc9_10.1 (constants.%U)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %U.as_type.loc11_15.2: type = facet_access_type %U.loc9_10.1 [symbolic = %U.as_type.loc11_15.2 (constants.%U.as_type)]
// CHECK:STDOUT:   %Y.lookup_impl_witness: <witness> = lookup_impl_witness %U.loc9_10.1, @Y [symbolic = %Y.lookup_impl_witness (constants.%Y.lookup_impl_witness.234)]
// CHECK:STDOUT:   %impl.elem0.loc11_15.2: %L.type = impl_witness_access %Y.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc11_15.2 (constants.%impl.elem0.be1)]
// CHECK:STDOUT:   %as_type.loc11_18.2: type = facet_access_type %impl.elem0.loc11_15.2 [symbolic = %as_type.loc11_18.2 (constants.%as_type.804)]
// CHECK:STDOUT:   %L.lookup_impl_witness: <witness> = lookup_impl_witness %impl.elem0.loc11_15.2, @L [symbolic = %L.lookup_impl_witness (constants.%L.lookup_impl_witness)]
// CHECK:STDOUT:   %impl.elem0.loc11_18.2: type = impl_witness_access %L.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc11_18.2 (constants.%impl.elem0.7b3)]
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     %.loc11_14: %Y.type = specific_constant %U.loc9_10.2, @C(constants.%U) [symbolic = %U.loc9_10.1 (constants.%U)]
// CHECK:STDOUT:     %U.ref: %Y.type = name_ref U, %.loc11_14 [symbolic = %U.loc9_10.1 (constants.%U)]
// CHECK:STDOUT:     %U.as_type.loc11_15.1: type = facet_access_type %U.ref [symbolic = %U.as_type.loc11_15.2 (constants.%U.as_type)]
// CHECK:STDOUT:     %.loc11_15: type = converted %U.ref, %U.as_type.loc11_15.1 [symbolic = %U.as_type.loc11_15.2 (constants.%U.as_type)]
// CHECK:STDOUT:     %Y1.ref: %Y.assoc_type = name_ref Y1, @Y1.%assoc0 [concrete = constants.%assoc0.289]
// CHECK:STDOUT:     %impl.elem0.loc11_15.1: %L.type = impl_witness_access constants.%Y.lookup_impl_witness.234, element0 [symbolic = %impl.elem0.loc11_15.2 (constants.%impl.elem0.be1)]
// CHECK:STDOUT:     %as_type.loc11_18.1: type = facet_access_type %impl.elem0.loc11_15.1 [symbolic = %as_type.loc11_18.2 (constants.%as_type.804)]
// CHECK:STDOUT:     %.loc11_18: type = converted %impl.elem0.loc11_15.1, %as_type.loc11_18.1 [symbolic = %as_type.loc11_18.2 (constants.%as_type.804)]
// CHECK:STDOUT:     %L1.ref: %L.assoc_type = name_ref L1, @L1.%assoc0 [concrete = constants.%assoc0.069]
// CHECK:STDOUT:     %impl.elem0.loc11_18.1: type = impl_witness_access constants.%L.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc11_18.2 (constants.%impl.elem0.7b3)]
// CHECK:STDOUT:     %C1: type = alias_binding C1, %impl.elem0.loc11_18.1 [symbolic = %impl.elem0.loc11_18.2 (constants.%impl.elem0.7b3)]
// CHECK:STDOUT:     %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type]
// CHECK:STDOUT:     complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%C.94d
// CHECK:STDOUT:     .U = <poisoned>
// CHECK:STDOUT:     .C1 = %C1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%T.loc14_15.2: %Y_where.type.d60) {
// CHECK:STDOUT:   %T.patt.loc14_15.2: %pattern_type.4d1 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc14_15.2 (constants.%T.patt.d78)]
// CHECK:STDOUT:   %T.loc14_15.1: %Y_where.type.d60 = symbolic_binding T, 0 [symbolic = %T.loc14_15.1 (constants.%T.334)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.loc25_6.2: type = facet_access_type %T.loc14_15.1 [symbolic = %T.as_type.loc25_6.2 (constants.%T.as_type.8a6)]
// CHECK:STDOUT:   %Y.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc14_15.1, @Y [symbolic = %Y.lookup_impl_witness (constants.%Y.lookup_impl_witness.29e)]
// CHECK:STDOUT:   %Y.facet.loc25_6.2: %Y.type = facet_value %T.as_type.loc25_6.2, (%Y.lookup_impl_witness) [symbolic = %Y.facet.loc25_6.2 (constants.%Y.facet.c87)]
// CHECK:STDOUT:   %C.loc25_6.2: type = class_type @C, @C(%Y.facet.loc25_6.2) [symbolic = %C.loc25_6.2 (constants.%C.141)]
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %C.loc25_6.2 [symbolic = %require_complete (constants.%require_complete)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %C.ref: %C.type = name_ref C, file.%C.decl [concrete = constants.%C.generic]
// CHECK:STDOUT:     %T.ref: %Y_where.type.d60 = name_ref T, %T.loc14_15.2 [symbolic = %T.loc14_15.1 (constants.%T.334)]
// CHECK:STDOUT:     %T.as_type.loc25_6.1: type = facet_access_type %T.ref [symbolic = %T.as_type.loc25_6.2 (constants.%T.as_type.8a6)]
// CHECK:STDOUT:     %Y.facet.loc25_6.1: %Y.type = facet_value %T.as_type.loc25_6.1, (constants.%Y.lookup_impl_witness.29e) [symbolic = %Y.facet.loc25_6.2 (constants.%Y.facet.c87)]
// CHECK:STDOUT:     %.loc25_6: %Y.type = converted %T.ref, %Y.facet.loc25_6.1 [symbolic = %Y.facet.loc25_6.2 (constants.%Y.facet.c87)]
// CHECK:STDOUT:     %C.loc25_6.1: type = class_type @C, @C(constants.%Y.facet.c87) [symbolic = %C.loc25_6.2 (constants.%C.141)]
// CHECK:STDOUT:     %.loc25_7: type = specific_constant @C.%C1, @C(constants.%Y.facet.c87) [concrete = constants.%empty_tuple.type]
// CHECK:STDOUT:     %C1.ref: type = name_ref C1, %.loc25_7 [concrete = constants.%empty_tuple.type]
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @L.WithSelf(constants.%Self.c2f) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @M.WithSelf(constants.%Self.0e6) {}
// CHECK:STDOUT:
// CHECK:STDOUT: specific @L.WithSelf(constants.%.Self.frozen.073) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @T.as_type.as.L.impl(constants.%T.0e6) {
// CHECK:STDOUT:   %T.patt.loc6_21.2 => constants.%T.patt.fa2
// CHECK:STDOUT:   %T.loc6_21.2 => constants.%T.0e6
// CHECK:STDOUT:   %T.as_type.loc6_26.2 => constants.%T.as_type.8e8
// CHECK:STDOUT:   %.loc6_48 => constants.%.72d
// CHECK:STDOUT:   %L.impl_witness.loc6_48.2 => constants.%L.impl_witness.b75
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @L.WithSelf(constants.%L.facet.0ba) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Y.WithSelf(constants.%Self.d08) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @C(constants.%U) {
// CHECK:STDOUT:   %U.patt.loc9_10.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc9_10.1 => constants.%U
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Y.WithSelf(constants.%U) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @L.WithSelf(constants.%impl.elem0.be1) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Y.WithSelf(constants.%.Self.frozen.645) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T.334) {
// CHECK:STDOUT:   %T.patt.loc14_15.2 => constants.%T.patt.d78
// CHECK:STDOUT:   %T.loc14_15.1 => constants.%T.334
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @C(constants.%Y.facet.c87) {
// CHECK:STDOUT:   %U.patt.loc9_10.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc9_10.1 => constants.%Y.facet.c87
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %U.as_type.loc11_15.2 => constants.%T.as_type.8a6
// CHECK:STDOUT:   %Y.lookup_impl_witness => constants.%Y.lookup_impl_witness.29e
// CHECK:STDOUT:   %impl.elem0.loc11_15.2 => constants.%impl.elem0.27d
// CHECK:STDOUT:   %as_type.loc11_18.2 => constants.%as_type.2df
// CHECK:STDOUT:   %L.lookup_impl_witness => constants.%L.impl_witness.bb8
// CHECK:STDOUT:   %impl.elem0.loc11_18.2 => constants.%empty_tuple.type
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @T.as_type.as.L.impl(constants.%M.facet) {
// CHECK:STDOUT:   %T.patt.loc6_21.2 => constants.%T.patt.fa2
// CHECK:STDOUT:   %T.loc6_21.2 => constants.%M.facet
// CHECK:STDOUT:   %T.as_type.loc6_26.2 => constants.%as_type.2df
// CHECK:STDOUT:   %.loc6_48 => constants.%.3aa
// CHECK:STDOUT:   %L.impl_witness.loc6_48.2 => constants.%L.impl_witness.bb8
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- require_specific_impl_definition_from_inside_impl_definition.carbon = $require_specific_impl_definition_from_inside_impl_definition
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %I.type: type = facet_type <@I> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.f4e: type = pattern_type %I.type [concrete]
// CHECK:STDOUT:   %U.patt: %pattern_type.f4e = symbolic_binding_pattern U, 0 [symbolic]
// CHECK:STDOUT:   %U: %I.type = symbolic_binding U, 0 [symbolic]
// CHECK:STDOUT:   %B.type: type = parameterized_class_name_type @B [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %B.generic: %B.type = struct_value () [concrete]
// CHECK:STDOUT:   %B.043: type = class_type @B, @B(%U) [symbolic]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %J.type: type = facet_type <@J> [concrete]
// CHECK:STDOUT:   %Self.823: %J.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %pattern_type.4a2: type = pattern_type %J.type [concrete]
// CHECK:STDOUT:   %T.patt.332: %pattern_type.4a2 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.823: %J.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.e20: type = facet_access_type %T.823 [symbolic]
// CHECK:STDOUT:   %.212: <witness> = impl_self_witness %T.823, @I [symbolic]
// CHECK:STDOUT:   %I.impl_witness.41b: <witness> = impl_witness @T.as_type.as.I.impl.%I.impl_witness_table, @T.as_type.as.I.impl(%T.823) [symbolic]
// CHECK:STDOUT:   %Self.185: %I.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %I.WithSelf.F.type.5fb: type = fn_type @I.WithSelf.F, @I.WithSelf(%Self.185) [symbolic]
// CHECK:STDOUT:   %I.WithSelf.F.c32: %I.WithSelf.F.type.5fb = struct_value () [symbolic]
// CHECK:STDOUT:   %I.assoc_type: type = assoc_entity_type @I [concrete]
// CHECK:STDOUT:   %assoc0.c30: %I.assoc_type = assoc_entity element0, @I.WithSelf.%I.WithSelf.F.decl [concrete]
// CHECK:STDOUT:   %V.patt: %pattern_type.4a2 = symbolic_binding_pattern V, 1 [symbolic]
// CHECK:STDOUT:   %V: %J.type = symbolic_binding V, 1 [symbolic]
// CHECK:STDOUT:   %V.as_type: type = facet_access_type %V [symbolic]
// CHECK:STDOUT:   %.534: <witness> = impl_self_witness %V, @I [symbolic]
// CHECK:STDOUT:   %I.impl_witness.425: <witness> = impl_witness @T.as_type.as.I.impl.%I.impl_witness_table, @T.as_type.as.I.impl(%V) [symbolic]
// CHECK:STDOUT:   %I.facet.1cc: %I.type = facet_value %V.as_type, (%I.impl_witness.425) [symbolic]
// CHECK:STDOUT:   %B.d46: type = class_type @B, @B(%I.facet.1cc) [symbolic]
// CHECK:STDOUT:   %.c2a: Core.Form = init_form %B.d46 [symbolic]
// CHECK:STDOUT:   %pattern_type.f26: type = pattern_type %B.d46 [symbolic]
// CHECK:STDOUT:   %return.param_patt.cd1: %pattern_type.f26 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.188: %pattern_type.f26 = return_slot_pattern %return.param_patt.cd1, %B.d46 [symbolic]
// CHECK:STDOUT:   %I.WithSelf.G.type.ac0: type = fn_type @I.WithSelf.G, @I.WithSelf(%Self.185) [symbolic]
// CHECK:STDOUT:   %I.WithSelf.G.19b: %I.WithSelf.G.type.ac0 = struct_value () [symbolic]
// CHECK:STDOUT:   %assoc1: %I.assoc_type = assoc_entity element1, @I.WithSelf.%I.WithSelf.G.decl [concrete]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.type.bb5: type = fn_type @T.as_type.as.I.impl.F, @T.as_type.as.I.impl(%T.823) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.26f: %T.as_type.as.I.impl.F.type.bb5 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.I.impl.G.type.fc3: type = fn_type @T.as_type.as.I.impl.G, @T.as_type.as.I.impl(%T.823) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.I.impl.G.e60: %T.as_type.as.I.impl.G.type.fc3 = struct_value () [symbolic]
// CHECK:STDOUT:   %I.facet.458: %I.type = facet_value %T.as_type.e20, (%I.impl_witness.41b) [symbolic]
// CHECK:STDOUT:   %I.WithSelf.F.type.ddb: type = fn_type @I.WithSelf.F, @I.WithSelf(%I.facet.458) [symbolic]
// CHECK:STDOUT:   %I.WithSelf.F.390: %I.WithSelf.F.type.ddb = struct_value () [symbolic]
// CHECK:STDOUT:   %I.WithSelf.G.type.20f: type = fn_type @I.WithSelf.G, @I.WithSelf(%I.facet.458) [symbolic]
// CHECK:STDOUT:   %I.WithSelf.G.9b5: %I.WithSelf.G.type.20f = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete.53c: <witness> = require_complete_type %B.d46 [symbolic]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %B.val.8fa: %B.d46 = struct_value () [symbolic]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %.ffd: <witness> = impl_self_witness %C, @J [symbolic_self]
// CHECK:STDOUT:   %J.impl_witness.3b5: <witness> = impl_witness @C.as.J.impl.%J.impl_witness_table [concrete]
// CHECK:STDOUT:   %J.facet.97a: %J.type = facet_value %C, (%J.impl_witness.3b5) [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %.b77: <witness> = impl_self_witness %D, @J [symbolic_self]
// CHECK:STDOUT:   %J.impl_witness.739: <witness> = impl_witness @D.as.J.impl.%J.impl_witness_table [concrete]
// CHECK:STDOUT:   %J.facet.30b: %J.type = facet_value %D, (%J.impl_witness.739) [concrete]
// CHECK:STDOUT:   %Use.type: type = fn_type @Use [concrete]
// CHECK:STDOUT:   %Use: %Use.type = struct_value () [concrete]
// CHECK:STDOUT:   %.b7f: <witness> = impl_self_witness %C, @I [symbolic_self]
// CHECK:STDOUT:   %I.impl_witness.7dc: <witness> = impl_witness @T.as_type.as.I.impl.%I.impl_witness_table, @T.as_type.as.I.impl(%J.facet.97a) [concrete]
// CHECK:STDOUT:   %I.facet.786: %I.type = facet_value %C, (%I.impl_witness.7dc) [concrete]
// CHECK:STDOUT:   %I.WithSelf.F.type.036: type = fn_type @I.WithSelf.F, @I.WithSelf(%I.facet.786) [concrete]
// CHECK:STDOUT:   %I.WithSelf.F.2a6: %I.WithSelf.F.type.036 = struct_value () [concrete]
// CHECK:STDOUT:   %I.WithSelf.G.type.be1: type = fn_type @I.WithSelf.G, @I.WithSelf(%I.facet.786) [concrete]
// CHECK:STDOUT:   %I.WithSelf.G.c17: %I.WithSelf.G.type.be1 = struct_value () [concrete]
// CHECK:STDOUT:   %.b3e: type = fn_type_with_self_type %I.WithSelf.G.type.be1, %I.facet.786 [concrete]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.type.833: type = fn_type @T.as_type.as.I.impl.F, @T.as_type.as.I.impl(%J.facet.97a) [concrete]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.52d: %T.as_type.as.I.impl.F.type.833 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.I.impl.G.type.bdf: type = fn_type @T.as_type.as.I.impl.G, @T.as_type.as.I.impl(%J.facet.97a) [concrete]
// CHECK:STDOUT:   %T.as_type.as.I.impl.G.1c4: %T.as_type.as.I.impl.G.type.bdf = struct_value () [concrete]
// CHECK:STDOUT:   %.393: <witness> = impl_self_witness %D, @I [symbolic_self]
// CHECK:STDOUT:   %I.impl_witness.8dd: <witness> = impl_witness @T.as_type.as.I.impl.%I.impl_witness_table, @T.as_type.as.I.impl(%J.facet.30b) [concrete]
// CHECK:STDOUT:   %I.facet.8ec: %I.type = facet_value %D, (%I.impl_witness.8dd) [concrete]
// CHECK:STDOUT:   %B.250: type = class_type @B, @B(%I.facet.8ec) [concrete]
// CHECK:STDOUT:   %.b36: Core.Form = init_form %B.250 [concrete]
// CHECK:STDOUT:   %pattern_type.9f3: type = pattern_type %B.250 [concrete]
// CHECK:STDOUT:   %return.param_patt.b62: %pattern_type.9f3 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.bee: %pattern_type.9f3 = return_slot_pattern %return.param_patt.b62, %B.250 [concrete]
// CHECK:STDOUT:   %T.as_type.as.I.impl.G.specific_fn: <specific function> = specific_function %T.as_type.as.I.impl.G.1c4, @T.as_type.as.I.impl.G(%J.facet.97a, %J.facet.30b) [concrete]
// CHECK:STDOUT:   %I.WithSelf.F.type.e10: type = fn_type @I.WithSelf.F, @I.WithSelf(%I.facet.8ec) [concrete]
// CHECK:STDOUT:   %I.WithSelf.F.425: %I.WithSelf.F.type.e10 = struct_value () [concrete]
// CHECK:STDOUT:   %I.WithSelf.G.type.ab0: type = fn_type @I.WithSelf.G, @I.WithSelf(%I.facet.8ec) [concrete]
// CHECK:STDOUT:   %I.WithSelf.G.6c0: %I.WithSelf.G.type.ab0 = struct_value () [concrete]
// CHECK:STDOUT:   %.56d: type = fn_type_with_self_type %I.WithSelf.F.type.e10, %I.facet.8ec [concrete]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.type.653: type = fn_type @T.as_type.as.I.impl.F, @T.as_type.as.I.impl(%J.facet.30b) [concrete]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.b36: %T.as_type.as.I.impl.F.type.653 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.I.impl.G.type.2a9: type = fn_type @T.as_type.as.I.impl.G, @T.as_type.as.I.impl(%J.facet.30b) [concrete]
// CHECK:STDOUT:   %T.as_type.as.I.impl.G.021: %T.as_type.as.I.impl.G.type.2a9 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.specific_fn: <specific function> = specific_function %T.as_type.as.I.impl.F.b36, @T.as_type.as.I.impl.F(%J.facet.30b) [concrete]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %B.val.156: %B.250 = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .I = %I.decl.loc4
// CHECK:STDOUT:     .B = %B.decl
// CHECK:STDOUT:     .J = %J.decl
// CHECK:STDOUT:     .C = %C.decl
// CHECK:STDOUT:     .D = %D.decl
// CHECK:STDOUT:     .Use = %Use.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %I.decl.loc4: type = interface_decl @I [concrete = constants.%I.type] {} {}
// CHECK:STDOUT:   %B.decl: %B.type = class_decl @B [concrete = constants.%B.generic] {
// CHECK:STDOUT:     %U.patt.loc6_10.1: %pattern_type.f4e = symbolic_binding_pattern U, 0 [symbolic = %U.patt.loc6_10.2 (constants.%U.patt)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc6: type = splice_block %I.ref [concrete = constants.%I.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %I.ref: type = name_ref I, file.%I.decl.loc4 [concrete = constants.%I.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %U.loc6_10.2: %I.type = symbolic_binding U, 0 [symbolic = %U.loc6_10.1 (constants.%U)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %J.decl: type = interface_decl @J [concrete = constants.%J.type] {} {}
// CHECK:STDOUT:   impl_decl @T.as_type.as.I.impl [concrete] {
// CHECK:STDOUT:     %T.patt.loc12_21.1: %pattern_type.4a2 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc12_21.2 (constants.%T.patt.332)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %T.ref.loc12: %J.type = name_ref T, %T.loc12_21.2 [symbolic = %T.loc12_21.1 (constants.%T.823)]
// CHECK:STDOUT:     %T.as_type.loc12_26.2: type = facet_access_type %T.ref.loc12 [symbolic = %T.as_type.loc12_26.1 (constants.%T.as_type.e20)]
// CHECK:STDOUT:     %.loc12_26: type = converted %T.ref.loc12, %T.as_type.loc12_26.2 [symbolic = %T.as_type.loc12_26.1 (constants.%T.as_type.e20)]
// CHECK:STDOUT:     %I.ref.loc12: type = name_ref I, file.%I.decl.loc4 [concrete = constants.%I.type]
// CHECK:STDOUT:     %.loc12_23: type = splice_block %J.ref.loc12 [concrete = constants.%J.type] {
// CHECK:STDOUT:       %.Self.frozen.loc12: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %J.ref.loc12: type = name_ref J, file.%J.decl [concrete = constants.%J.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc12_21.2: %J.type = symbolic_binding T, 0 [symbolic = %T.loc12_21.1 (constants.%T.823)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc12: <witness> = impl_self_witness @T.as_type.as.I.impl.%.loc12_26, @I [symbolic = @T.as_type.as.I.impl.%.loc12_32 (constants.%.212)]
// CHECK:STDOUT:   %I.decl.loc14: type = interface_decl @I [concrete = constants.%I.type] {} {}
// CHECK:STDOUT:   impl_decl @T.as_type.as.I.impl [concrete] {
// CHECK:STDOUT:     %T.patt.loc12_21.1: %pattern_type.4a2 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc12_21.2 (constants.%T.patt.332)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %T.ref.loc19: %J.type = name_ref T, %T.loc19 [symbolic = %T.loc12_21.1 (constants.%T.823)]
// CHECK:STDOUT:     %T.as_type.loc19: type = facet_access_type %T.ref.loc19 [symbolic = %T.as_type.loc12_26.1 (constants.%T.as_type.e20)]
// CHECK:STDOUT:     %.loc19_26: type = converted %T.ref.loc19, %T.as_type.loc19 [symbolic = %T.as_type.loc12_26.1 (constants.%T.as_type.e20)]
// CHECK:STDOUT:     %I.ref.loc19: type = name_ref I, file.%I.decl.loc4 [concrete = constants.%I.type]
// CHECK:STDOUT:     %.loc19_23: type = splice_block %J.ref.loc19 [concrete = constants.%J.type] {
// CHECK:STDOUT:       %.Self.frozen.loc19: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %J.ref.loc19: type = name_ref J, file.%J.decl [concrete = constants.%J.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc19: %J.type = symbolic_binding T, 0 [symbolic = %T.loc12_21.1 (constants.%T.823)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc19: <witness> = impl_self_witness @T.as_type.as.I.impl.%.loc19_26, @I [symbolic = @T.as_type.as.I.impl.%.loc12_32 (constants.%.212)]
// CHECK:STDOUT:   %C.decl: type = class_decl @C [concrete = constants.%C] {} {}
// CHECK:STDOUT:   impl_decl @C.as.J.impl [concrete] {} {
// CHECK:STDOUT:     %C.ref: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %J.ref: type = name_ref J, file.%J.decl [concrete = constants.%J.type]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc32: <witness> = impl_self_witness @C.as.J.impl.%C.ref, @J [symbolic_self = constants.%.ffd]
// CHECK:STDOUT:   %D.decl: type = class_decl @D [concrete = constants.%D] {} {}
// CHECK:STDOUT:   impl_decl @D.as.J.impl [concrete] {} {
// CHECK:STDOUT:     %D.ref: type = name_ref D, file.%D.decl [concrete = constants.%D]
// CHECK:STDOUT:     %J.ref: type = name_ref J, file.%J.decl [concrete = constants.%J.type]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc35: <witness> = impl_self_witness @D.as.J.impl.%D.ref, @J [symbolic_self = constants.%.b77]
// CHECK:STDOUT:   %Use.decl: %Use.type = fn_decl @Use [concrete = constants.%Use] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: interface @I {
// CHECK:STDOUT:   %Self: %I.type = symbolic_binding Self, 0 [symbolic = constants.%Self.185]
// CHECK:STDOUT:   %I.WithSelf.decl = interface_with_self_decl @I [concrete]
// CHECK:STDOUT:
// CHECK:STDOUT: !with Self:
// CHECK:STDOUT:   %I.WithSelf.F.decl: @I.WithSelf.%I.WithSelf.F.type (%I.WithSelf.F.type.5fb) = fn_decl @I.WithSelf.F [symbolic = @I.WithSelf.%I.WithSelf.F (constants.%I.WithSelf.F.c32)] {} {}
// CHECK:STDOUT:   %assoc0: %I.assoc_type = assoc_entity element0, %I.WithSelf.F.decl [concrete = constants.%assoc0.c30]
// CHECK:STDOUT:   %I.WithSelf.G.decl: @I.WithSelf.%I.WithSelf.G.type (%I.WithSelf.G.type.ac0) = fn_decl @I.WithSelf.G [symbolic = @I.WithSelf.%I.WithSelf.G (constants.%I.WithSelf.G.19b)] {
// CHECK:STDOUT:     %V.patt.loc16_17.1: %pattern_type.4a2 = symbolic_binding_pattern V, 1 [symbolic = %V.patt.loc16_17.2 (constants.%V.patt)]
// CHECK:STDOUT:     %return.param_patt.loc16_28.1: @I.WithSelf.G.%pattern_type (%pattern_type.f26) = out_param_pattern [symbolic = %return.param_patt.loc16_28.2 (constants.%return.param_patt.cd1)]
// CHECK:STDOUT:     %return.patt.loc16_22.1: @I.WithSelf.G.%pattern_type (%pattern_type.f26) = return_slot_pattern %return.param_patt.loc16_28.1, %B.loc16_28.2 [symbolic = %return.patt.loc16_22.2 (constants.%return.patt.188)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %B.ref: %B.type = name_ref B, file.%B.decl [concrete = constants.%B.generic]
// CHECK:STDOUT:     %V.ref: %J.type = name_ref V, %V.loc16_17.2 [symbolic = %V.loc16_17.1 (constants.%V)]
// CHECK:STDOUT:     %V.as_type.loc16_28.2: type = facet_access_type %V.ref [symbolic = %V.as_type.loc16_28.1 (constants.%V.as_type)]
// CHECK:STDOUT:     %I.facet.loc16_28.2: %I.type = facet_value %V.as_type.loc16_28.2, (constants.%I.impl_witness.425) [symbolic = %I.facet.loc16_28.1 (constants.%I.facet.1cc)]
// CHECK:STDOUT:     %.loc16_28.2: %I.type = converted %V.ref, %I.facet.loc16_28.2 [symbolic = %I.facet.loc16_28.1 (constants.%I.facet.1cc)]
// CHECK:STDOUT:     %B.loc16_28.2: type = class_type @B, @B(constants.%I.facet.1cc) [symbolic = %B.loc16_28.1 (constants.%B.d46)]
// CHECK:STDOUT:     %.loc16_28.3: Core.Form = init_form %B.loc16_28.2 [symbolic = %.loc16_28.1 (constants.%.c2a)]
// CHECK:STDOUT:     %.loc16_19: type = splice_block %J.ref [concrete = constants.%J.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %J.ref: type = name_ref J, file.%J.decl [concrete = constants.%J.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %V.loc16_17.2: %J.type = symbolic_binding V, 1 [symbolic = %V.loc16_17.1 (constants.%V)]
// CHECK:STDOUT:     %return.param: ref @I.WithSelf.G.%B.loc16_28.1 (%B.d46) = out_param call_param0
// CHECK:STDOUT:     %return: ref @I.WithSelf.G.%B.loc16_28.1 (%B.d46) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %assoc1: %I.assoc_type = assoc_entity element1, %I.WithSelf.G.decl [concrete = constants.%assoc1]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = %Self
// CHECK:STDOUT:   .J = <poisoned>
// CHECK:STDOUT:   .B = <poisoned>
// CHECK:STDOUT:   .F = @I.WithSelf.%assoc0
// CHECK:STDOUT:   .J = <poisoned>
// CHECK:STDOUT:   .B = <poisoned>
// CHECK:STDOUT:   .G = @I.WithSelf.%assoc1
// CHECK:STDOUT:   witness = (@I.WithSelf.%I.WithSelf.F.decl, @I.WithSelf.%I.WithSelf.G.decl)
// CHECK:STDOUT:
// CHECK:STDOUT: !requires:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: interface @J {
// CHECK:STDOUT:   %Self: %J.type = symbolic_binding Self, 0 [symbolic = constants.%Self.823]
// CHECK:STDOUT:   %J.WithSelf.decl = interface_with_self_decl @J [concrete]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = %Self
// CHECK:STDOUT:   witness = ()
// CHECK:STDOUT:
// CHECK:STDOUT: !requires:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic final impl @T.as_type.as.I.impl(%T.loc12_21.2: %J.type) {
// CHECK:STDOUT:   %T.patt.loc12_21.2: %pattern_type.4a2 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc12_21.2 (constants.%T.patt.332)]
// CHECK:STDOUT:   %T.loc12_21.1: %J.type = symbolic_binding T, 0 [symbolic = %T.loc12_21.1 (constants.%T.823)]
// CHECK:STDOUT:   %T.as_type.loc12_26.1: type = facet_access_type %T.loc12_21.1 [symbolic = %T.as_type.loc12_26.1 (constants.%T.as_type.e20)]
// CHECK:STDOUT:   %.loc12_32: <witness> = impl_self_witness %T.loc12_21.1, @I [symbolic = %.loc12_32 (constants.%.212)]
// CHECK:STDOUT:   %I.impl_witness.loc12_32.2: <witness> = impl_witness %I.impl_witness_table, @T.as_type.as.I.impl(%T.loc12_21.1) [symbolic = %I.impl_witness.loc12_32.2 (constants.%I.impl_witness.41b)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.type: type = fn_type @T.as_type.as.I.impl.F, @T.as_type.as.I.impl(%T.loc12_21.1) [symbolic = %T.as_type.as.I.impl.F.type (constants.%T.as_type.as.I.impl.F.type.bb5)]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F: @T.as_type.as.I.impl.%T.as_type.as.I.impl.F.type (%T.as_type.as.I.impl.F.type.bb5) = struct_value () [symbolic = %T.as_type.as.I.impl.F (constants.%T.as_type.as.I.impl.F.26f)]
// CHECK:STDOUT:   %T.as_type.as.I.impl.G.type: type = fn_type @T.as_type.as.I.impl.G, @T.as_type.as.I.impl(%T.loc12_21.1) [symbolic = %T.as_type.as.I.impl.G.type (constants.%T.as_type.as.I.impl.G.type.fc3)]
// CHECK:STDOUT:   %T.as_type.as.I.impl.G: @T.as_type.as.I.impl.%T.as_type.as.I.impl.G.type (%T.as_type.as.I.impl.G.type.fc3) = struct_value () [symbolic = %T.as_type.as.I.impl.G (constants.%T.as_type.as.I.impl.G.e60)]
// CHECK:STDOUT:
// CHECK:STDOUT:   final impl: %.loc12_26 as %I.ref.loc12 {
// CHECK:STDOUT:     %T.as_type.as.I.impl.F.decl: @T.as_type.as.I.impl.%T.as_type.as.I.impl.F.type (%T.as_type.as.I.impl.F.type.bb5) = fn_decl @T.as_type.as.I.impl.F [symbolic = @T.as_type.as.I.impl.%T.as_type.as.I.impl.F (constants.%T.as_type.as.I.impl.F.26f)] {} {}
// CHECK:STDOUT:     %T.as_type.as.I.impl.G.decl: @T.as_type.as.I.impl.%T.as_type.as.I.impl.G.type (%T.as_type.as.I.impl.G.type.fc3) = fn_decl @T.as_type.as.I.impl.G [symbolic = @T.as_type.as.I.impl.%T.as_type.as.I.impl.G (constants.%T.as_type.as.I.impl.G.e60)] {
// CHECK:STDOUT:       %V.patt.loc25_17.1: %pattern_type.4a2 = symbolic_binding_pattern V, 1 [symbolic = %V.patt.loc25_17.2 (constants.%V.patt)]
// CHECK:STDOUT:       %return.param_patt.loc25_28.1: @T.as_type.as.I.impl.G.%pattern_type (%pattern_type.f26) = out_param_pattern [symbolic = %return.param_patt.loc25_28.2 (constants.%return.param_patt.cd1)]
// CHECK:STDOUT:       %return.patt.loc25_22.1: @T.as_type.as.I.impl.G.%pattern_type (%pattern_type.f26) = return_slot_pattern %return.param_patt.loc25_28.1, %B.loc25_28.2 [symbolic = %return.patt.loc25_22.2 (constants.%return.patt.188)]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %B.ref: %B.type = name_ref B, file.%B.decl [concrete = constants.%B.generic]
// CHECK:STDOUT:       %V.ref: %J.type = name_ref V, %V.loc25_17.2 [symbolic = %V.loc25_17.1 (constants.%V)]
// CHECK:STDOUT:       %V.as_type.loc25_28.2: type = facet_access_type %V.ref [symbolic = %V.as_type.loc25_28.1 (constants.%V.as_type)]
// CHECK:STDOUT:       %I.facet.loc25_28.2: %I.type = facet_value %V.as_type.loc25_28.2, (constants.%I.impl_witness.425) [symbolic = %I.facet.loc25_28.1 (constants.%I.facet.1cc)]
// CHECK:STDOUT:       %.loc25_28.2: %I.type = converted %V.ref, %I.facet.loc25_28.2 [symbolic = %I.facet.loc25_28.1 (constants.%I.facet.1cc)]
// CHECK:STDOUT:       %B.loc25_28.2: type = class_type @B, @B(constants.%I.facet.1cc) [symbolic = %B.loc25_28.1 (constants.%B.d46)]
// CHECK:STDOUT:       %.loc25_28.3: Core.Form = init_form %B.loc25_28.2 [symbolic = %.loc25_28.1 (constants.%.c2a)]
// CHECK:STDOUT:       %.loc25_19: type = splice_block %J.ref [concrete = constants.%J.type] {
// CHECK:STDOUT:         %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:         %J.ref: type = name_ref J, file.%J.decl [concrete = constants.%J.type]
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %V.loc25_17.2: %J.type = symbolic_binding V, 1 [symbolic = %V.loc25_17.1 (constants.%V)]
// CHECK:STDOUT:       %return.param: ref @T.as_type.as.I.impl.G.%B.loc25_28.1 (%B.d46) = out_param call_param0
// CHECK:STDOUT:       %return: ref @T.as_type.as.I.impl.G.%B.loc25_28.1 (%B.d46) = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %I.impl_witness_table = impl_witness_table (%T.as_type.as.I.impl.F.decl, %T.as_type.as.I.impl.G.decl), @T.as_type.as.I.impl [concrete]
// CHECK:STDOUT:     %I.impl_witness.loc12_32.1: <witness> = impl_witness %I.impl_witness_table, @T.as_type.as.I.impl(constants.%T.823) [symbolic = %I.impl_witness.loc12_32.2 (constants.%I.impl_witness.41b)]
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .F = %T.as_type.as.I.impl.F.decl
// CHECK:STDOUT:     .J = <poisoned>
// CHECK:STDOUT:     .B = <poisoned>
// CHECK:STDOUT:     .G = %T.as_type.as.I.impl.G.decl
// CHECK:STDOUT:     extend %I.ref.loc12
// CHECK:STDOUT:     witness = %I.impl_witness.loc12_32.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @C.as.J.impl: %C.ref as %J.ref {
// CHECK:STDOUT:   %J.impl_witness_table = impl_witness_table (), @C.as.J.impl [concrete]
// CHECK:STDOUT:   %J.impl_witness: <witness> = impl_witness %J.impl_witness_table [concrete = constants.%J.impl_witness.3b5]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   extend %J.ref
// CHECK:STDOUT:   witness = %J.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: impl @D.as.J.impl: %D.ref as %J.ref {
// CHECK:STDOUT:   %J.impl_witness_table = impl_witness_table (), @D.as.J.impl [concrete]
// CHECK:STDOUT:   %J.impl_witness: <witness> = impl_witness %J.impl_witness_table [concrete = constants.%J.impl_witness.739]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   extend %J.ref
// CHECK:STDOUT:   witness = %J.impl_witness
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @B(%U.loc6_10.2: %I.type) {
// CHECK:STDOUT:   %U.patt.loc6_10.2: %pattern_type.f4e = symbolic_binding_pattern U, 0 [symbolic = %U.patt.loc6_10.2 (constants.%U.patt)]
// CHECK:STDOUT:   %U.loc6_10.1: %I.type = symbolic_binding U, 0 [symbolic = %U.loc6_10.1 (constants.%U)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     %.loc7: %I.type = specific_constant %U.loc6_10.2, @B(constants.%U) [symbolic = %U.loc6_10.1 (constants.%U)]
// CHECK:STDOUT:     %U.ref: %I.type = name_ref U, %.loc7 [symbolic = %U.loc6_10.1 (constants.%U)]
// CHECK:STDOUT:     %B1: %I.type = alias_binding B1, %U.ref [symbolic = %U.loc6_10.1 (constants.%U)]
// CHECK:STDOUT:     %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type.357]
// CHECK:STDOUT:     complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%B.043
// CHECK:STDOUT:     .U = <poisoned>
// CHECK:STDOUT:     .B1 = %B1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @C {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type.357]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%C
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @D {
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%empty_struct_type [concrete = constants.%complete_type.357]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%D
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @I.WithSelf.F(@I.%Self: %I.type) {
// CHECK:STDOUT:   fn();
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @I.WithSelf.G(@I.%Self: %I.type, %V.loc16_17.2: %J.type) {
// CHECK:STDOUT:   %V.patt.loc16_17.2: %pattern_type.4a2 = symbolic_binding_pattern V, 1 [symbolic = %V.patt.loc16_17.2 (constants.%V.patt)]
// CHECK:STDOUT:   %V.loc16_17.1: %J.type = symbolic_binding V, 1 [symbolic = %V.loc16_17.1 (constants.%V)]
// CHECK:STDOUT:   %V.as_type.loc16_28.1: type = facet_access_type %V.loc16_17.1 [symbolic = %V.as_type.loc16_28.1 (constants.%V.as_type)]
// CHECK:STDOUT:   %I.impl_witness: <witness> = impl_witness @T.as_type.as.I.impl.%I.impl_witness_table, @T.as_type.as.I.impl(%V.loc16_17.1) [symbolic = %I.impl_witness (constants.%I.impl_witness.425)]
// CHECK:STDOUT:   %I.facet.loc16_28.1: %I.type = facet_value %V.as_type.loc16_28.1, (%I.impl_witness) [symbolic = %I.facet.loc16_28.1 (constants.%I.facet.1cc)]
// CHECK:STDOUT:   %B.loc16_28.1: type = class_type @B, @B(%I.facet.loc16_28.1) [symbolic = %B.loc16_28.1 (constants.%B.d46)]
// CHECK:STDOUT:   %.loc16_28.1: Core.Form = init_form %B.loc16_28.1 [symbolic = %.loc16_28.1 (constants.%.c2a)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %B.loc16_28.1 [symbolic = %pattern_type (constants.%pattern_type.f26)]
// CHECK:STDOUT:   %return.param_patt.loc16_28.2: @I.WithSelf.G.%pattern_type (%pattern_type.f26) = out_param_pattern [symbolic = %return.param_patt.loc16_28.2 (constants.%return.param_patt.cd1)]
// CHECK:STDOUT:   %return.patt.loc16_22.2: @I.WithSelf.G.%pattern_type (%pattern_type.f26) = return_slot_pattern %return.param_patt.loc16_28.2, %B.loc16_28.1 [symbolic = %return.patt.loc16_22.2 (constants.%return.patt.188)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() -> out %return.param: @I.WithSelf.G.%B.loc16_28.1 (%B.d46);
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @T.as_type.as.I.impl.F(@T.as_type.as.I.impl.%T.loc19: %J.type) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @T.as_type.as.I.impl.G(@T.as_type.as.I.impl.%T.loc19: %J.type, %V.loc25_17.2: %J.type) {
// CHECK:STDOUT:   %V.patt.loc25_17.2: %pattern_type.4a2 = symbolic_binding_pattern V, 1 [symbolic = %V.patt.loc25_17.2 (constants.%V.patt)]
// CHECK:STDOUT:   %V.loc25_17.1: %J.type = symbolic_binding V, 1 [symbolic = %V.loc25_17.1 (constants.%V)]
// CHECK:STDOUT:   %V.as_type.loc25_28.1: type = facet_access_type %V.loc25_17.1 [symbolic = %V.as_type.loc25_28.1 (constants.%V.as_type)]
// CHECK:STDOUT:   %I.impl_witness: <witness> = impl_witness @T.as_type.as.I.impl.%I.impl_witness_table, @T.as_type.as.I.impl(%V.loc25_17.1) [symbolic = %I.impl_witness (constants.%I.impl_witness.425)]
// CHECK:STDOUT:   %I.facet.loc25_28.1: %I.type = facet_value %V.as_type.loc25_28.1, (%I.impl_witness) [symbolic = %I.facet.loc25_28.1 (constants.%I.facet.1cc)]
// CHECK:STDOUT:   %B.loc25_28.1: type = class_type @B, @B(%I.facet.loc25_28.1) [symbolic = %B.loc25_28.1 (constants.%B.d46)]
// CHECK:STDOUT:   %.loc25_28.1: Core.Form = init_form %B.loc25_28.1 [symbolic = %.loc25_28.1 (constants.%.c2a)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %B.loc25_28.1 [symbolic = %pattern_type (constants.%pattern_type.f26)]
// CHECK:STDOUT:   %return.param_patt.loc25_28.2: @T.as_type.as.I.impl.G.%pattern_type (%pattern_type.f26) = out_param_pattern [symbolic = %return.param_patt.loc25_28.2 (constants.%return.param_patt.cd1)]
// CHECK:STDOUT:   %return.patt.loc25_22.2: @T.as_type.as.I.impl.G.%pattern_type (%pattern_type.f26) = return_slot_pattern %return.param_patt.loc25_28.2, %B.loc25_28.1 [symbolic = %return.patt.loc25_22.2 (constants.%return.patt.188)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %B.loc25_28.1 [symbolic = %require_complete (constants.%require_complete.53c)]
// CHECK:STDOUT:   %B.val: @T.as_type.as.I.impl.G.%B.loc25_28.1 (%B.d46) = struct_value () [symbolic = %B.val (constants.%B.val.8fa)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() -> out %return.param: @T.as_type.as.I.impl.G.%B.loc25_28.1 (%B.d46) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %.loc26_13.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:     %.loc26_13.2: init @T.as_type.as.I.impl.G.%B.loc25_28.1 (%B.d46) to %return.param = class_init () [symbolic = %B.val (constants.%B.val.8fa)]
// CHECK:STDOUT:     %.loc26_14: init @T.as_type.as.I.impl.G.%B.loc25_28.1 (%B.d46) = converted %.loc26_13.1, %.loc26_13.2 [symbolic = %B.val (constants.%B.val.8fa)]
// CHECK:STDOUT:     return %.loc26_14 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Use() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %C.ref: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:   %I.ref.loc46: type = name_ref I, file.%I.decl.loc4 [concrete = constants.%I.type]
// CHECK:STDOUT:   %G.ref: %I.assoc_type = name_ref G, @I.WithSelf.%assoc1 [concrete = constants.%assoc1]
// CHECK:STDOUT:   %I.facet: %I.type = facet_value %C.ref, (constants.%I.impl_witness.7dc) [concrete = constants.%I.facet.786]
// CHECK:STDOUT:   %.loc46_19: %I.type = converted %C.ref, %I.facet [concrete = constants.%I.facet.786]
// CHECK:STDOUT:   %impl.elem1: %.b3e = impl_witness_access constants.%I.impl_witness.7dc, element1 [concrete = constants.%T.as_type.as.I.impl.G.1c4]
// CHECK:STDOUT:   %D.ref: type = name_ref D, file.%D.decl [concrete = constants.%D]
// CHECK:STDOUT:   %J.facet: %J.type = facet_value %D.ref, (constants.%J.impl_witness.739) [concrete = constants.%J.facet.30b]
// CHECK:STDOUT:   %.loc46_27.1: %J.type = converted %D.ref, %J.facet [concrete = constants.%J.facet.30b]
// CHECK:STDOUT:   %specific_fn.loc46: <specific function> = specific_function %impl.elem1, @T.as_type.as.I.impl.G(constants.%J.facet.97a, constants.%J.facet.30b) [concrete = constants.%T.as_type.as.I.impl.G.specific_fn]
// CHECK:STDOUT:   %.loc46_27.2: ref %B.250 = temporary_storage
// CHECK:STDOUT:   %T.as_type.as.I.impl.G.call: init %B.250 to %.loc46_27.2 = call %specific_fn.loc46()
// CHECK:STDOUT:   %.loc46_28: %I.type = specific_constant @B.%B1, @B(constants.%I.facet.8ec) [concrete = constants.%I.facet.8ec]
// CHECK:STDOUT:   %B1.ref: %I.type = name_ref B1, %.loc46_28 [concrete = constants.%I.facet.8ec]
// CHECK:STDOUT:   %.loc46_27.3: ref %B.250 = temporary %.loc46_27.2, %T.as_type.as.I.impl.G.call
// CHECK:STDOUT:   %D_As_I: %I.type = alias_binding D_As_I, %B1.ref [concrete = constants.%I.facet.8ec]
// CHECK:STDOUT:   %D_As_I.ref: %I.type = name_ref D_As_I, %D_As_I [concrete = constants.%I.facet.8ec]
// CHECK:STDOUT:   %I.ref.loc50: type = name_ref I, file.%I.decl.loc4 [concrete = constants.%I.type]
// CHECK:STDOUT:   %F.ref: %I.assoc_type = name_ref F, @I.WithSelf.%assoc0 [concrete = constants.%assoc0.c30]
// CHECK:STDOUT:   %impl.elem0: %.56d = impl_witness_access constants.%I.impl_witness.8dd, element0 [concrete = constants.%T.as_type.as.I.impl.F.b36]
// CHECK:STDOUT:   %specific_fn.loc50: <specific function> = specific_function %impl.elem0, @T.as_type.as.I.impl.F(constants.%J.facet.30b) [concrete = constants.%T.as_type.as.I.impl.F.specific_fn]
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.call: init %empty_tuple.type = call %specific_fn.loc50()
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc50(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @B(constants.%U) {
// CHECK:STDOUT:   %U.patt.loc6_10.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc6_10.1 => constants.%U
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @J.WithSelf(constants.%Self.823) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @T.as_type.as.I.impl(constants.%T.823) {
// CHECK:STDOUT:   %T.patt.loc12_21.2 => constants.%T.patt.332
// CHECK:STDOUT:   %T.loc12_21.1 => constants.%T.823
// CHECK:STDOUT:   %T.as_type.loc12_26.1 => constants.%T.as_type.e20
// CHECK:STDOUT:   %.loc12_32 => constants.%.212
// CHECK:STDOUT:   %I.impl_witness.loc12_32.2 => constants.%I.impl_witness.41b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.type => constants.%T.as_type.as.I.impl.F.type.bb5
// CHECK:STDOUT:   %T.as_type.as.I.impl.F => constants.%T.as_type.as.I.impl.F.26f
// CHECK:STDOUT:   %T.as_type.as.I.impl.G.type => constants.%T.as_type.as.I.impl.G.type.fc3
// CHECK:STDOUT:   %T.as_type.as.I.impl.G => constants.%T.as_type.as.I.impl.G.e60
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf(constants.%Self.185) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Self => constants.%Self.185
// CHECK:STDOUT:   %I.WithSelf.F.type => constants.%I.WithSelf.F.type.5fb
// CHECK:STDOUT:   %I.WithSelf.F => constants.%I.WithSelf.F.c32
// CHECK:STDOUT:   %I.WithSelf.G.type => constants.%I.WithSelf.G.type.ac0
// CHECK:STDOUT:   %I.WithSelf.G => constants.%I.WithSelf.G.19b
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf.F(constants.%Self.185) {}
// CHECK:STDOUT:
// CHECK:STDOUT: specific @T.as_type.as.I.impl(constants.%V) {
// CHECK:STDOUT:   %T.patt.loc12_21.2 => constants.%T.patt.332
// CHECK:STDOUT:   %T.loc12_21.1 => constants.%V
// CHECK:STDOUT:   %T.as_type.loc12_26.1 => constants.%V.as_type
// CHECK:STDOUT:   %.loc12_32 => constants.%.534
// CHECK:STDOUT:   %I.impl_witness.loc12_32.2 => constants.%I.impl_witness.425
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @B(constants.%I.facet.1cc) {
// CHECK:STDOUT:   %U.patt.loc6_10.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc6_10.1 => constants.%I.facet.1cc
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf.G(constants.%Self.185, constants.%V) {
// CHECK:STDOUT:   %V.patt.loc16_17.2 => constants.%V.patt
// CHECK:STDOUT:   %V.loc16_17.1 => constants.%V
// CHECK:STDOUT:   %V.as_type.loc16_28.1 => constants.%V.as_type
// CHECK:STDOUT:   %I.impl_witness => constants.%I.impl_witness.425
// CHECK:STDOUT:   %I.facet.loc16_28.1 => constants.%I.facet.1cc
// CHECK:STDOUT:   %B.loc16_28.1 => constants.%B.d46
// CHECK:STDOUT:   %.loc16_28.1 => constants.%.c2a
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.f26
// CHECK:STDOUT:   %return.param_patt.loc16_28.2 => constants.%return.param_patt.cd1
// CHECK:STDOUT:   %return.patt.loc16_22.2 => constants.%return.patt.188
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @T.as_type.as.I.impl.F(constants.%T.823) {}
// CHECK:STDOUT:
// CHECK:STDOUT: specific @T.as_type.as.I.impl.G(constants.%T.823, constants.%V) {
// CHECK:STDOUT:   %V.patt.loc25_17.2 => constants.%V.patt
// CHECK:STDOUT:   %V.loc25_17.1 => constants.%V
// CHECK:STDOUT:   %V.as_type.loc25_28.1 => constants.%V.as_type
// CHECK:STDOUT:   %I.impl_witness => constants.%I.impl_witness.425
// CHECK:STDOUT:   %I.facet.loc25_28.1 => constants.%I.facet.1cc
// CHECK:STDOUT:   %B.loc25_28.1 => constants.%B.d46
// CHECK:STDOUT:   %.loc25_28.1 => constants.%.c2a
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.f26
// CHECK:STDOUT:   %return.param_patt.loc25_28.2 => constants.%return.param_patt.cd1
// CHECK:STDOUT:   %return.patt.loc25_22.2 => constants.%return.patt.188
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf(constants.%I.facet.458) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Self => constants.%I.facet.458
// CHECK:STDOUT:   %I.WithSelf.F.type => constants.%I.WithSelf.F.type.ddb
// CHECK:STDOUT:   %I.WithSelf.F => constants.%I.WithSelf.F.390
// CHECK:STDOUT:   %I.WithSelf.G.type => constants.%I.WithSelf.G.type.20f
// CHECK:STDOUT:   %I.WithSelf.G => constants.%I.WithSelf.G.9b5
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf.F(constants.%I.facet.458) {}
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf.G(constants.%I.facet.458, constants.%V) {
// CHECK:STDOUT:   %V.patt.loc16_17.2 => constants.%V.patt
// CHECK:STDOUT:   %V.loc16_17.1 => constants.%V
// CHECK:STDOUT:   %V.as_type.loc16_28.1 => constants.%V.as_type
// CHECK:STDOUT:   %I.impl_witness => constants.%I.impl_witness.425
// CHECK:STDOUT:   %I.facet.loc16_28.1 => constants.%I.facet.1cc
// CHECK:STDOUT:   %B.loc16_28.1 => constants.%B.d46
// CHECK:STDOUT:   %.loc16_28.1 => constants.%.c2a
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.f26
// CHECK:STDOUT:   %return.param_patt.loc16_28.2 => constants.%return.param_patt.cd1
// CHECK:STDOUT:   %return.patt.loc16_22.2 => constants.%return.patt.188
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @J.WithSelf(constants.%J.facet.97a) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @J.WithSelf(constants.%J.facet.30b) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @T.as_type.as.I.impl(constants.%J.facet.97a) {
// CHECK:STDOUT:   %T.patt.loc12_21.2 => constants.%T.patt.332
// CHECK:STDOUT:   %T.loc12_21.1 => constants.%J.facet.97a
// CHECK:STDOUT:   %T.as_type.loc12_26.1 => constants.%C
// CHECK:STDOUT:   %.loc12_32 => constants.%.b7f
// CHECK:STDOUT:   %I.impl_witness.loc12_32.2 => constants.%I.impl_witness.7dc
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.type => constants.%T.as_type.as.I.impl.F.type.833
// CHECK:STDOUT:   %T.as_type.as.I.impl.F => constants.%T.as_type.as.I.impl.F.52d
// CHECK:STDOUT:   %T.as_type.as.I.impl.G.type => constants.%T.as_type.as.I.impl.G.type.bdf
// CHECK:STDOUT:   %T.as_type.as.I.impl.G => constants.%T.as_type.as.I.impl.G.1c4
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf(constants.%I.facet.786) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Self => constants.%I.facet.786
// CHECK:STDOUT:   %I.WithSelf.F.type => constants.%I.WithSelf.F.type.036
// CHECK:STDOUT:   %I.WithSelf.F => constants.%I.WithSelf.F.2a6
// CHECK:STDOUT:   %I.WithSelf.G.type => constants.%I.WithSelf.G.type.be1
// CHECK:STDOUT:   %I.WithSelf.G => constants.%I.WithSelf.G.c17
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @T.as_type.as.I.impl.G(constants.%J.facet.97a, constants.%J.facet.30b) {
// CHECK:STDOUT:   %V.patt.loc25_17.2 => constants.%V.patt
// CHECK:STDOUT:   %V.loc25_17.1 => constants.%J.facet.30b
// CHECK:STDOUT:   %V.as_type.loc25_28.1 => constants.%D
// CHECK:STDOUT:   %I.impl_witness => constants.%I.impl_witness.8dd
// CHECK:STDOUT:   %I.facet.loc25_28.1 => constants.%I.facet.8ec
// CHECK:STDOUT:   %B.loc25_28.1 => constants.%B.250
// CHECK:STDOUT:   %.loc25_28.1 => constants.%.b36
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.9f3
// CHECK:STDOUT:   %return.param_patt.loc25_28.2 => constants.%return.param_patt.b62
// CHECK:STDOUT:   %return.patt.loc25_22.2 => constants.%return.patt.bee
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.357
// CHECK:STDOUT:   %B.val => constants.%B.val.156
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @T.as_type.as.I.impl(constants.%J.facet.30b) {
// CHECK:STDOUT:   %T.patt.loc12_21.2 => constants.%T.patt.332
// CHECK:STDOUT:   %T.loc12_21.1 => constants.%J.facet.30b
// CHECK:STDOUT:   %T.as_type.loc12_26.1 => constants.%D
// CHECK:STDOUT:   %.loc12_32 => constants.%.393
// CHECK:STDOUT:   %I.impl_witness.loc12_32.2 => constants.%I.impl_witness.8dd
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %T.as_type.as.I.impl.F.type => constants.%T.as_type.as.I.impl.F.type.653
// CHECK:STDOUT:   %T.as_type.as.I.impl.F => constants.%T.as_type.as.I.impl.F.b36
// CHECK:STDOUT:   %T.as_type.as.I.impl.G.type => constants.%T.as_type.as.I.impl.G.type.2a9
// CHECK:STDOUT:   %T.as_type.as.I.impl.G => constants.%T.as_type.as.I.impl.G.021
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @B(constants.%I.facet.8ec) {
// CHECK:STDOUT:   %U.patt.loc6_10.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc6_10.1 => constants.%I.facet.8ec
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @I.WithSelf(constants.%I.facet.8ec) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %Self => constants.%I.facet.8ec
// CHECK:STDOUT:   %I.WithSelf.F.type => constants.%I.WithSelf.F.type.e10
// CHECK:STDOUT:   %I.WithSelf.F => constants.%I.WithSelf.F.425
// CHECK:STDOUT:   %I.WithSelf.G.type => constants.%I.WithSelf.G.type.ab0
// CHECK:STDOUT:   %I.WithSelf.G => constants.%I.WithSelf.G.6c0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @T.as_type.as.I.impl.F(constants.%J.facet.30b) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
