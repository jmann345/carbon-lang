// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/default_init.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/default_init.carbon

// --- var_uninit.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn F[template T: type](x: T) -> T {
  var y: T;
  y = x;
  return y;
}
//@dump-sem-ir-end

fn Use() -> i32 {
  return F(5 as i32);
}

// --- class_method_var_uninit.carbon
library "[[@TEST_NAME]]";

class Stack(template T: type) {
  var top: T;
  fn Peek(self) -> T {
    var y: T;
    y = self.top;
    return y;
  }
}

fn Use(s: Stack(i32)) -> i32 {
  return s.Peek();
}

// --- var_uninit_associated_type.carbon
library "[[@TEST_NAME]]";

interface Container {
  let Elem: type;
  fn Get(self) -> Elem;
}

class Ints {
  var n: i32;
  impl as Container where .Elem = i32 {
    fn Get(self) -> i32 { return self.n; }
  }
}

fn F[template T: Container](x: T) -> i32 {
  var e: T.Elem;
  e = x.Get();
  return e + 1;
}

fn Use(n: Ints) -> i32 {
  return F(n);
}

// --- class_alias_var_uninit.carbon
library "[[@TEST_NAME]]";

class X {
  alias Inner = i32;
}

class C(template T: type) {
  alias B = T.Inner;
  fn Make() -> i32 {
    var b: B;
    b = 5;
    return b;
  }
}

fn Use() -> i32 {
  return C(X).Make();
}

// --- class_alias_field_name.carbon
library "[[@TEST_NAME]]";

class X {
  var n: i32;
}

// An alias of a name the template parameter declares, here a field, is not
// converted to a value: its category is the field name's in each specific.
class C(template T: type) {
  alias N = T.n;
  fn Get(x: T) -> i32 { return x.(N); }
}

fn Use() -> i32 {
  return C(X).Get({.n = 7});
}

// --- fail_alias_of_template_call_on_instantiation.carbon
library "[[@TEST_NAME]]";

class X {
  fn Make() -> i32 { return 1; }
}

// `alias A = X.Make();` is rejected where it is written, because the call is a
// runtime value; the template's alias is rejected the same way for each
// specific, in the class and in the member function that uses it.
class C(template T: type) {
  // CHECK:STDERR:        ╭─┤ fail_alias_of_template_call_on_instantiation.carbon:[[@LINE+12]]:13
  // CHECK:STDERR: ->     │   alias A = T.Make();
  // CHECK:STDERR:        ·             ━━━━┳━━━
  // CHECK:STDERR:        ·                 ┗━━┫ error: alias refers to a runtime value
  // CHECK:STDERR:        ·                    ┃        [AliasRequiresConstantValue]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   return C(X).F();
  // CHECK:STDERR:        ·          ───┬──
  // CHECK:STDERR:        ·             ╰──┤ in monomorphization of `C(X)` here [ResolvingSpecificHere]
  // CHECK:STDERR:        ·             ╰────┤ in completion of type `C(X)` here [InTypeCompletion]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  alias A = T.Make();
  // CHECK:STDERR:        ╭─┤ fail_alias_of_template_call_on_instantiation.carbon:[[@LINE+11]]:26
  // CHECK:STDERR: ->     │   fn F() -> i32 { return A; }
  // CHECK:STDERR:        ·                          ┳
  // CHECK:STDERR:        ·                          ┗━━┫ error: alias refers to a runtime value
  // CHECK:STDERR:        ·                             ┃        [AliasRequiresConstantValue]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   return C(X).F();
  // CHECK:STDERR:        ·          ───┬──
  // CHECK:STDERR:        ·             ╰──┤ in monomorphization of `F()` here [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn F() -> i32 { return A; }
}

fn Use() -> i32 {
  return C(X).F();
}

// --- alias_constant_through_specific.carbon
library "[[@TEST_NAME]]";

interface HasN {
  let N: i32;
}

class X {
  extend impl as HasN where .N = 5 {}
}

// An alias of a template-dependent constant, named through a concrete
// specific from a function that is not generic: the use's category is the
// category of the alias's value in that specific, a constant, and not the
// template's, whose value is known only for each specific.
class C(template T: type) {
  alias A = T.N;
}

fn Take(n: i32) -> i32 { return n; }

//@dump-sem-ir-begin
fn Use() -> i32 {
  let a: i32 = C(X).A;
  return Take(C(X).A) + a;
}
//@dump-sem-ir-end

// --- fail_var_uninit_tuple_on_instantiation.carbon
library "[[@TEST_NAME]]";

fn F[template T: type](x: T) -> T {
  // CHECK:STDERR:        ╭─┤ fail_var_uninit_tuple_on_instantiation.carbon:[[@LINE+13]]:3
  // CHECK:STDERR: ->     │   var y: T;
  // CHECK:STDERR:        ·   ┳━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot access member of interface `Core.DefaultOrUnformed` in type
  // CHECK:STDERR:        ·      ┃        `(i32, i32)` that does not implement that interface
  // CHECK:STDERR:        ·      ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   return F(t);
  // CHECK:STDERR:        ·          ┬
  // CHECK:STDERR:        ·          ╰──┤ in monomorphization of `F((i32, i32))` here
  // CHECK:STDERR:        ·             │ [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var y: T;
  y = x;
  return y;
}

fn Use(t: (i32, i32)) -> (i32, i32) {
  return F(t);
}

// --- template_interface_concrete_self.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn Widen(template U: type, x: i32) -> U {
  return x;
}
//@dump-sem-ir-end

fn Use(x: i32) -> i64 {
  return Widen(i64, x);
}


// --- template_interface_facet_value.carbon
library "[[@TEST_NAME]]";

interface Tag(T: type) {}
class W {}
impl i32 as Tag(W) {}

fn F(template U: type) {
  let unused t: Tag(U) = i32;
}

fn Use() {
  F(W);
}

// --- template_interface_final_impl.carbon
library "[[@TEST_NAME]]";

interface Tag(T: type) {
  fn Id() -> i32;
}
final impl forall [T: type] i32 as Tag(T) {
  fn Id() -> i32 { return 3; }
}

//@dump-sem-ir-begin
fn Get[template U: type](unused u: U) -> i32 {
  return (i32 as Tag(U)).Id();
}
//@dump-sem-ir-end

fn Use() -> i32 {
  return Get(true);
}

// CHECK:STDOUT: --- var_uninit.carbon = $var_uninit
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.a4c109.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67db0b.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d1c4.1: type = pattern_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %x.param_patt.91d: %pattern_type.51d1c4.1 = value_param_pattern [template]
// CHECK:STDOUT:   %x.patt.260: %pattern_type.51d1c4.1 = wrapper_binding_pattern x, %x.param_patt.91d [template]
// CHECK:STDOUT:   %.184347.1: Core.Form = init_form %T.67db0b.1 [template]
// CHECK:STDOUT:   %return.param_patt.41d2d9.1: %pattern_type.51d1c4.1 = out_param_pattern [template]
// CHECK:STDOUT:   %return.patt.b39: %pattern_type.51d1c4.1 = return_slot_pattern %return.param_patt.41d2d9.1, %T.67db0b.1 [template]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.9443dd.1: <witness> = require_complete_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %y.patt.a54: %pattern_type.51d1c4.1 = ref_binding_pattern y [template]
// CHECK:STDOUT:   %y.var_patt.0b4: %pattern_type.51d1c4.1 = var_pattern %y.patt.a54 [template]
// CHECK:STDOUT:   %DefaultOrUnformed.type: type = facet_type <@DefaultOrUnformed> [concrete]
// CHECK:STDOUT:   %Self.e79: %DefaultOrUnformed.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOrUnformed.WithSelf.Op.type.47f: type = fn_type @DefaultOrUnformed.WithSelf.Op, @DefaultOrUnformed.WithSelf(%Self.e79) [symbolic]
// CHECK:STDOUT:   %DefaultOrUnformed.WithSelf.Op.3e9: %DefaultOrUnformed.WithSelf.Op.type.47f = struct_value () [symbolic]
// CHECK:STDOUT:   %DefaultOrUnformed.lookup_impl_witness: <witness> = lookup_impl_witness %T.67db0b.1, @DefaultOrUnformed [template]
// CHECK:STDOUT:   %DefaultOrUnformed.facet.986: %DefaultOrUnformed.type = facet_value %T.67db0b.1, (%DefaultOrUnformed.lookup_impl_witness) [template]
// CHECK:STDOUT:   %.77d: type = type_of_inst @F.%Op [template]
// CHECK:STDOUT:   %.984: %.77d = splice_inst @F.%Op [template]
// CHECK:STDOUT:   %.b48: type = type_of_inst @F.%.loc5_11.8 [template]
// CHECK:STDOUT:   %.e18: %.b48 = splice_inst @F.%.loc5_11.8 [template]
// CHECK:STDOUT:   %tuple.type.f7a: type = tuple_type (<instruction>) [concrete]
// CHECK:STDOUT:   %.38eedf.1: %T.67db0b.1 = splice_inst @F.%tuple.elem0.loc5 [template]
// CHECK:STDOUT:   %.1db: type = type_of_inst @F.%tuple.elem0.loc6 [template]
// CHECK:STDOUT:   %.f42: %.1db = splice_inst @F.%tuple.elem0.loc6 [template]
// CHECK:STDOUT:   %require_complete.2fe: <witness> = require_complete_type %.1db [template]
// CHECK:STDOUT:   %.9b7: %.1db = splice_inst @F.%.loc6_5.8 [template]
// CHECK:STDOUT:   %.8e7: %empty_tuple.type = splice_inst @F.%.loc6_5.10 [template]
// CHECK:STDOUT:   %.38eedf.2: %T.67db0b.1 = splice_inst @F.%tuple.elem0.loc7 [template]
// CHECK:STDOUT:   %.1a2: %empty_tuple.type = splice_inst @F.%.loc7_11.5 [template]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %.75e: type = type_of_inst @F.%.loc5_3.6 [template]
// CHECK:STDOUT:   %.c46: %.75e = splice_inst @F.%.loc5_3.6 [template]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %x.param_patt.051: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.0f7: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt.051 [concrete]
// CHECK:STDOUT:   %y.patt.0fd: %pattern_type.d94 = ref_binding_pattern y [concrete]
// CHECK:STDOUT:   %y.var_patt.f66: %pattern_type.d94 = var_pattern %y.patt.0fd [concrete]
// CHECK:STDOUT:   %UnformedInit.type: type = facet_type <@UnformedInit> [concrete]
// CHECK:STDOUT:   %T.699: %UnformedInit.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DefaultOrUnformed.impl.Op.type.424: type = fn_type @T.as_type.as.DefaultOrUnformed.impl.Op.2, @T.as_type.as.DefaultOrUnformed.impl.e91(%T.699) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DefaultOrUnformed.impl.Op.e70: %T.as_type.as.DefaultOrUnformed.impl.Op.type.424 = struct_value () [symbolic]
// CHECK:STDOUT:   %UnformedInit.impl_witness.aa0: <witness> = impl_witness imports.%UnformedInit.impl_witness_table.9ec, @Int.as.UnformedInit.impl(%int_32) [concrete]
// CHECK:STDOUT:   %UnformedInit.facet: %UnformedInit.type = facet_value %i32, (%UnformedInit.impl_witness.aa0) [concrete]
// CHECK:STDOUT:   %DefaultOrUnformed.impl_witness.6db: <witness> = impl_witness imports.%DefaultOrUnformed.impl_witness_table.a67, @T.as_type.as.DefaultOrUnformed.impl.e91(%UnformedInit.facet) [concrete]
// CHECK:STDOUT:   %DefaultOrUnformed.facet.56c: %DefaultOrUnformed.type = facet_value %i32, (%DefaultOrUnformed.impl_witness.6db) [concrete]
// CHECK:STDOUT:   %DefaultOrUnformed.WithSelf.Op.type.25b: type = fn_type @DefaultOrUnformed.WithSelf.Op, @DefaultOrUnformed.WithSelf(%DefaultOrUnformed.facet.56c) [concrete]
// CHECK:STDOUT:   %DefaultOrUnformed.assoc_type: type = assoc_entity_type @DefaultOrUnformed [concrete]
// CHECK:STDOUT:   %assoc0.bf8: %DefaultOrUnformed.assoc_type = assoc_entity element0, imports.%Core.import_ref.e09 [concrete]
// CHECK:STDOUT:   %.5ad: type = fn_type_with_self_type %DefaultOrUnformed.WithSelf.Op.type.25b, %DefaultOrUnformed.facet.56c [concrete]
// CHECK:STDOUT:   %T.as_type.as.DefaultOrUnformed.impl.Op.type.059: type = fn_type @T.as_type.as.DefaultOrUnformed.impl.Op.2, @T.as_type.as.DefaultOrUnformed.impl.e91(%UnformedInit.facet) [concrete]
// CHECK:STDOUT:   %T.as_type.as.DefaultOrUnformed.impl.Op.fb3: %T.as_type.as.DefaultOrUnformed.impl.Op.type.059 = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f5b: %.5ad = splice_block %impl.elem0.41a [concrete = %T.as_type.as.DefaultOrUnformed.impl.Op.fb3] {
// CHECK:STDOUT:       %as_type.19c: type = facet_access_type %DefaultOrUnformed.facet.56c [concrete = %i32]
// CHECK:STDOUT:       %.160: type = converted %DefaultOrUnformed.facet.56c, %as_type.19c [concrete = %i32]
// CHECK:STDOUT:       %Op.ref: %DefaultOrUnformed.assoc_type = name_ref Op, imports.%Core.import_ref.f0d [concrete = %assoc0.bf8]
// CHECK:STDOUT:       %impl.elem0.41a: %.5ad = impl_witness_access %DefaultOrUnformed.impl_witness.6db, element0 [concrete = %T.as_type.as.DefaultOrUnformed.impl.Op.fb3]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.d27: init %i32 = splice_block %T.as_type.as.DefaultOrUnformed.impl.Op.call {
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %T.as_type.as.DefaultOrUnformed.impl.Op.call: init %i32 = call %T.as_type.as.DefaultOrUnformed.impl.Op.specific_fn.e00520.2()
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.295: init %i32 = splice_block %.d27 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple.24243e.1: %tuple.type.f7a = tuple_value (%inst.splice_block.426619.3) [concrete]
// CHECK:STDOUT:   %AssignWith.type.496: type = facet_type <@AssignWith, @AssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.a8b: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.7b7(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.4bb: %Int.as.AssignWith.impl.Op.type.a8b = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.impl_witness.fae: <witness> = impl_witness imports.%AssignWith.impl_witness_table.db3, @Int.as.AssignWith.impl.7b7(%int_32) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.cea: %AssignWith.type.496 = facet_value %i32, (%AssignWith.impl_witness.fae) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.837: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%i32, %AssignWith.facet.cea) [concrete]
// CHECK:STDOUT:   %.f13: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.837, %AssignWith.facet.cea [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.5d8: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.7b7(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.fa5: %Int.as.AssignWith.impl.Op.type.5d8 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.443: <specific function> = specific_function %Int.as.AssignWith.impl.Op.fa5, @Int.as.AssignWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.40b: init %empty_tuple.type = splice_block %Int.as.AssignWith.impl.Op.call {
// CHECK:STDOUT:       %.04c: %i32 = specific_inst @F.%x.ref, @F(%i32)
// CHECK:STDOUT:       %.84eaee.2: ref %i32 = specific_inst @F.%y.ref.loc6, @F(%i32)
// CHECK:STDOUT:       %impl.elem0.a18: %.f13 = impl_witness_access %AssignWith.impl_witness.fae, element0 [concrete = %Int.as.AssignWith.impl.Op.fa5]
// CHECK:STDOUT:       %bound_method.973: <bound method> = bound_method %.84eaee.2, %impl.elem0.a18
// CHECK:STDOUT:       %specific_fn.d1a: <specific function> = specific_function %impl.elem0.a18, @Int.as.AssignWith.impl.Op.1(%int_32) [concrete = %Int.as.AssignWith.impl.Op.specific_fn.443]
// CHECK:STDOUT:       %bound_method.4f4: <bound method> = bound_method %.84eaee.2, %specific_fn.d1a
// CHECK:STDOUT:       %Int.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.4f4(%.84eaee.2, %.04c)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple.24243e.2: %tuple.type.f7a = tuple_value (%inst.splice_block.426619.4) [concrete]
// CHECK:STDOUT:   %complete_type.782: <witness> = complete_type_witness %empty_tuple.type [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f829: init %empty_tuple.type = splice_block %.40b {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c66: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.0fb: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c66, %Copy.facet [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.1ce: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.ec0: %Int.as.Copy.impl.Op.type.1ce = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.ec0, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.4f3: init %i32 = splice_block %Int.as.Copy.impl.Op.call {
// CHECK:STDOUT:       %.84eaee.1: ref %i32 = specific_inst @F.%y.ref.loc7, @F(%i32)
// CHECK:STDOUT:       %.a30: %i32 = acquire_value %.84eaee.1
// CHECK:STDOUT:       %impl.elem0.6a3: %.0fb = impl_witness_access %Copy.impl_witness.a09, element0 [concrete = %Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:       %bound_method.cf8: <bound method> = bound_method %.a30, %impl.elem0.6a3
// CHECK:STDOUT:       %specific_fn.21e: <specific function> = specific_function %impl.elem0.6a3, @Int.as.Copy.impl.Op(%int_32) [concrete = %Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:       %bound_method.d41: <bound method> = bound_method %.a30, %specific_fn.21e
// CHECK:STDOUT:       %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.d41(%.a30)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple.24243e.3: %tuple.type.f7a = tuple_value (%inst.splice_block.426619.7) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc5_3.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.825: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6dc: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.825) [concrete]
// CHECK:STDOUT:   %Destroy.facet.99af88.1: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.6dc, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.9: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.9c2: init %empty_tuple.type = splice_block %SelfDestruct.call {
// CHECK:STDOUT:       %.fa7: ref %i32 = specific_inst @F.%y.var, @F(%i32)
// CHECK:STDOUT:       %Destroy.facet.99af88.2: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.6dc, %custom_witness.b80ef6.2) [concrete = %Destroy.facet.99af88.1]
// CHECK:STDOUT:       %.6c856a.1: %Destroy.type = converted %i32, %Destroy.facet.99af88.2 [concrete = %Destroy.facet.99af88.1]
// CHECK:STDOUT:       %Destroy.facet.99af88.3: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.6dc, %custom_witness.b80ef6.2) [concrete = %Destroy.facet.99af88.1]
// CHECK:STDOUT:       %.6c856a.2: %Destroy.type = converted %i32, %Destroy.facet.99af88.3 [concrete = %Destroy.facet.99af88.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.2715c7.2(%.fa7)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.f0d: %DefaultOrUnformed.assoc_type = import_ref Core//prelude/default, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc0.bf8]
// CHECK:STDOUT:   %Core.import_ref.e14: @T.as_type.as.DefaultOrUnformed.impl.e91.%T.as_type.as.DefaultOrUnformed.impl.Op.type (%T.as_type.as.DefaultOrUnformed.impl.Op.type.424) = import_ref Core//prelude/default, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DefaultOrUnformed.impl.e91.%T.as_type.as.DefaultOrUnformed.impl.Op (constants.%T.as_type.as.DefaultOrUnformed.impl.Op.e70)]
// CHECK:STDOUT:   %DefaultOrUnformed.impl_witness_table.a67 = impl_witness_table (%Core.import_ref.e14), @T.as_type.as.DefaultOrUnformed.impl.e91 [concrete]
// CHECK:STDOUT:   %UnformedInit.impl_witness_table.9ec = impl_witness_table (), @Int.as.UnformedInit.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.e09: @DefaultOrUnformed.WithSelf.%DefaultOrUnformed.WithSelf.Op.type (%DefaultOrUnformed.WithSelf.Op.type.47f) = import_ref Core//prelude/default, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOrUnformed.WithSelf.%DefaultOrUnformed.WithSelf.Op (constants.%DefaultOrUnformed.WithSelf.Op.3e9)]
// CHECK:STDOUT:   %Core.import_ref.a175: @Int.as.AssignWith.impl.7b7.%Int.as.AssignWith.impl.Op.type (%Int.as.AssignWith.impl.Op.type.a8b) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.7b7.%Int.as.AssignWith.impl.Op (constants.%Int.as.AssignWith.impl.Op.4bb)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.db3 = impl_witness_table (%Core.import_ref.a175), @Int.as.AssignWith.impl.7b7 [concrete]
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.d14: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.d14), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %T.patt.loc4_16.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc4_16.2 (constants.%T.patt.a4c109.1)]
// CHECK:STDOUT:     %x.param_patt.loc4_25.1: @F.%pattern_type (%pattern_type.51d1c4.1) = value_param_pattern [template = %x.param_patt.loc4_25.2 (constants.%x.param_patt.91d)]
// CHECK:STDOUT:     %x.patt.loc4_25.1: @F.%pattern_type (%pattern_type.51d1c4.1) = wrapper_binding_pattern x, %x.param_patt.loc4_25.1 [template = %x.patt.loc4_25.2 (constants.%x.patt.260)]
// CHECK:STDOUT:     %return.param_patt.loc4_33.1: @F.%pattern_type (%pattern_type.51d1c4.1) = out_param_pattern [template = %return.param_patt.loc4_33.2 (constants.%return.param_patt.41d2d9.1)]
// CHECK:STDOUT:     %return.patt.loc4_30.1: @F.%pattern_type (%pattern_type.51d1c4.1) = return_slot_pattern %return.param_patt.loc4_33.1, %T.ref.loc4_33 [template = %return.patt.loc4_30.2 (constants.%return.patt.b39)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %T.ref.loc4_33: type = name_ref T, %T.loc4_16.2 [template = %T.loc4_16.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %.loc4_33.2: Core.Form = init_form %T.ref.loc4_33 [template = %.loc4_33.1 (constants.%.184347.1)]
// CHECK:STDOUT:     %.loc4_18.1: type = splice_block %.loc4_18.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc4_18.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc4_16.2: type = symbolic_binding T, 0, template [template = %T.loc4_16.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %x.param: @F.%T.loc4_16.1 (%T.67db0b.1) = value_param call_param0
// CHECK:STDOUT:     %T.ref.loc4_27: type = name_ref T, %T.loc4_16.2 [template = %T.loc4_16.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %x: @F.%T.loc4_16.1 (%T.67db0b.1) = wrapper_binding x, %x.param
// CHECK:STDOUT:     %return.param: ref @F.%T.loc4_16.1 (%T.67db0b.1) = out_param call_param1
// CHECK:STDOUT:     %return: ref @F.%T.loc4_16.1 (%T.67db0b.1) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%T.loc4_16.2: type) {
// CHECK:STDOUT:   %T.patt.loc4_16.2: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc4_16.2 (constants.%T.patt.a4c109.1)]
// CHECK:STDOUT:   %T.loc4_16.1: type = symbolic_binding T, 0, template [template = %T.loc4_16.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc4_16.1 [template = %pattern_type (constants.%pattern_type.51d1c4.1)]
// CHECK:STDOUT:   %x.param_patt.loc4_25.2: @F.%pattern_type (%pattern_type.51d1c4.1) = value_param_pattern [template = %x.param_patt.loc4_25.2 (constants.%x.param_patt.91d)]
// CHECK:STDOUT:   %x.patt.loc4_25.2: @F.%pattern_type (%pattern_type.51d1c4.1) = wrapper_binding_pattern x, %x.param_patt.loc4_25.2 [template = %x.patt.loc4_25.2 (constants.%x.patt.260)]
// CHECK:STDOUT:   %.loc4_33.1: Core.Form = init_form %T.loc4_16.1 [template = %.loc4_33.1 (constants.%.184347.1)]
// CHECK:STDOUT:   %return.param_patt.loc4_33.2: @F.%pattern_type (%pattern_type.51d1c4.1) = out_param_pattern [template = %return.param_patt.loc4_33.2 (constants.%return.param_patt.41d2d9.1)]
// CHECK:STDOUT:   %return.patt.loc4_30.2: @F.%pattern_type (%pattern_type.51d1c4.1) = return_slot_pattern %return.param_patt.loc4_33.2, %T.loc4_16.1 [template = %return.patt.loc4_30.2 (constants.%return.patt.b39)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc4: <witness> = require_complete_type %T.loc4_16.1 [template = %require_complete.loc4 (constants.%require_complete.9443dd.1)]
// CHECK:STDOUT:   %y.patt.loc5_8.2: @F.%pattern_type (%pattern_type.51d1c4.1) = ref_binding_pattern y [template = %y.patt.loc5_8.2 (constants.%y.patt.a54)]
// CHECK:STDOUT:   %y.var_patt.loc5_3.2: @F.%pattern_type (%pattern_type.51d1c4.1) = var_pattern %y.patt.loc5_8.2 [template = %y.var_patt.loc5_3.2 (constants.%y.var_patt.0b4)]
// CHECK:STDOUT:   %DefaultOrUnformed.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc4_16.1, @DefaultOrUnformed [template = %DefaultOrUnformed.lookup_impl_witness (constants.%DefaultOrUnformed.lookup_impl_witness)]
// CHECK:STDOUT:   %DefaultOrUnformed.facet.loc5_11.2: %DefaultOrUnformed.type = facet_value %T.loc4_16.1, (%DefaultOrUnformed.lookup_impl_witness) [template = %DefaultOrUnformed.facet.loc5_11.2 (constants.%DefaultOrUnformed.facet.986)]
// CHECK:STDOUT:   %Op: <instruction> = access_member_action %.loc5_11.1, Op [template]
// CHECK:STDOUT:   %.loc5_11.6: type = type_of_inst %Op [template = %.loc5_11.6 (constants.%.77d)]
// CHECK:STDOUT:   %.loc5_11.7: @F.%.loc5_11.6 (%.77d) = splice_inst %Op [template = %.loc5_11.7 (constants.%.984)]
// CHECK:STDOUT:   %.loc5_11.8: <instruction> = call_action (%.loc5_11.3), false [template]
// CHECK:STDOUT:   %.loc5_11.9: type = type_of_inst %.loc5_11.8 [template = %.loc5_11.9 (constants.%.b48)]
// CHECK:STDOUT:   %.loc5_11.10: @F.%.loc5_11.9 (%.b48) = splice_inst %.loc5_11.8 [template = %.loc5_11.10 (constants.%.e18)]
// CHECK:STDOUT:   %.loc5_3.4: %tuple.type.f7a = initialize_action %.loc5_11.5, %T.loc4_16.1, %y.var, none, false [template]
// CHECK:STDOUT:   %tuple.elem0.loc5: <instruction> = tuple_access %.loc5_3.4, element0 [template]
// CHECK:STDOUT:   %.loc5_3.5: @F.%T.loc4_16.1 (%T.67db0b.1) = splice_inst %tuple.elem0.loc5 [template = %.loc5_3.5 (constants.%.38eedf.1)]
// CHECK:STDOUT:   %.loc6_5.5: %tuple.type.f7a = assign_action %y.ref.loc6, %x.ref [template]
// CHECK:STDOUT:   %tuple.elem0.loc6: <instruction> = tuple_access %.loc6_5.5, element0 [template]
// CHECK:STDOUT:   %.loc6_5.6: type = type_of_inst %tuple.elem0.loc6 [template = %.loc6_5.6 (constants.%.1db)]
// CHECK:STDOUT:   %.loc6_5.7: @F.%.loc6_5.6 (%.1db) = splice_inst %tuple.elem0.loc6 [template = %.loc6_5.7 (constants.%.f42)]
// CHECK:STDOUT:   %require_complete.loc6: <witness> = require_complete_type %.loc6_5.6 [template = %require_complete.loc6 (constants.%require_complete.2fe)]
// CHECK:STDOUT:   %.loc6_5.8: <instruction> = convert_to_category_action %.loc6_5.2, element9 [template]
// CHECK:STDOUT:   %.loc6_5.9: @F.%.loc6_5.6 (%.1db) = splice_inst %.loc6_5.8 [template = %.loc6_5.9 (constants.%.9b7)]
// CHECK:STDOUT:   %.loc6_5.10: <instruction> = destroy_temporaries_action (%.loc6_5.8), invalid [template]
// CHECK:STDOUT:   %.loc6_5.11: %empty_tuple.type = splice_inst %.loc6_5.10 [template = %.loc6_5.11 (constants.%.8e7)]
// CHECK:STDOUT:   %.loc7_11.3: %tuple.type.f7a = initialize_action %y.ref.loc7, %T.loc4_16.1, %return.param, none, false [template]
// CHECK:STDOUT:   %tuple.elem0.loc7: <instruction> = tuple_access %.loc7_11.3, element0 [template]
// CHECK:STDOUT:   %.loc7_11.4: @F.%T.loc4_16.1 (%T.67db0b.1) = splice_inst %tuple.elem0.loc7 [template = %.loc7_11.4 (constants.%.38eedf.2)]
// CHECK:STDOUT:   %.loc7_11.5: <instruction> = destroy_temporaries_action (%.loc7_11.3, %.loc5_3.4, %.loc5_11.8, %Op), invalid [template]
// CHECK:STDOUT:   %.loc7_11.6: %empty_tuple.type = splice_inst %.loc7_11.5 [template = %.loc7_11.6 (constants.%.1a2)]
// CHECK:STDOUT:   %.loc5_3.6: <instruction> = call_action (constants.%SelfDestruct, %y.var), true [template]
// CHECK:STDOUT:   %.loc5_3.7: type = type_of_inst %.loc5_3.6 [template = %.loc5_3.7 (constants.%.75e)]
// CHECK:STDOUT:   %.loc5_3.8: @F.%.loc5_3.7 (%.75e) = splice_inst %.loc5_3.6 [template = %.loc5_3.8 (constants.%.c46)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @F.%T.loc4_16.1 (%T.67db0b.1)) -> out %return.param: @F.%T.loc4_16.1 (%T.67db0b.1) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %y.var: ref @F.%T.loc4_16.1 (%T.67db0b.1) = var_storage %y.var_patt.loc5_3.1
// CHECK:STDOUT:     %DefaultOrUnformed.facet.loc5_11.1: %DefaultOrUnformed.type = facet_value constants.%T.67db0b.1, (constants.%DefaultOrUnformed.lookup_impl_witness) [template = %DefaultOrUnformed.facet.loc5_11.2 (constants.%DefaultOrUnformed.facet.986)]
// CHECK:STDOUT:     %.loc5_11.1: %DefaultOrUnformed.type = converted constants.%T.67db0b.1, %DefaultOrUnformed.facet.loc5_11.1 [template = %DefaultOrUnformed.facet.loc5_11.2 (constants.%DefaultOrUnformed.facet.986)]
// CHECK:STDOUT:     %.loc5_11.2: type = type_of_inst %Op [template = %.loc5_11.6 (constants.%.77d)]
// CHECK:STDOUT:     %.loc5_11.3: @F.%.loc5_11.6 (%.77d) = splice_inst %Op [template = %.loc5_11.7 (constants.%.984)]
// CHECK:STDOUT:     %.loc5_11.4: type = type_of_inst %.loc5_11.8 [template = %.loc5_11.9 (constants.%.b48)]
// CHECK:STDOUT:     %.loc5_11.5: @F.%.loc5_11.9 (%.b48) = splice_inst %.loc5_11.8 [template = %.loc5_11.10 (constants.%.e18)]
// CHECK:STDOUT:     %.loc5_3.1: @F.%T.loc4_16.1 (%T.67db0b.1) = splice_inst %tuple.elem0.loc5 [template = %.loc5_3.5 (constants.%.38eedf.1)]
// CHECK:STDOUT:     assign %y.var, %.loc5_3.1
// CHECK:STDOUT:     %T.ref.loc5: type = name_ref T, %T.loc4_16.2 [template = %T.loc4_16.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %y: ref @F.%T.loc4_16.1 (%T.67db0b.1) = wrapper_binding y, %y.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %y.patt.loc5_8.1: @F.%pattern_type (%pattern_type.51d1c4.1) = ref_binding_pattern y [template = %y.patt.loc5_8.2 (constants.%y.patt.a54)]
// CHECK:STDOUT:       %y.var_patt.loc5_3.1: @F.%pattern_type (%pattern_type.51d1c4.1) = var_pattern %y.patt.loc5_8.1 [template = %y.var_patt.loc5_3.2 (constants.%y.var_patt.0b4)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %y.ref.loc6: ref @F.%T.loc4_16.1 (%T.67db0b.1) = name_ref y, %y
// CHECK:STDOUT:     %x.ref: @F.%T.loc4_16.1 (%T.67db0b.1) = name_ref x, %x
// CHECK:STDOUT:     %.loc6_5.1: type = type_of_inst %tuple.elem0.loc6 [template = %.loc6_5.6 (constants.%.1db)]
// CHECK:STDOUT:     %.loc6_5.2: @F.%.loc6_5.6 (%.1db) = splice_inst %tuple.elem0.loc6 [template = %.loc6_5.7 (constants.%.f42)]
// CHECK:STDOUT:     %.loc6_5.3: @F.%.loc6_5.6 (%.1db) = splice_inst %.loc6_5.8 [template = %.loc6_5.9 (constants.%.9b7)]
// CHECK:STDOUT:     %.loc6_5.4: %empty_tuple.type = splice_inst %.loc6_5.10 [template = %.loc6_5.11 (constants.%.8e7)]
// CHECK:STDOUT:     %y.ref.loc7: ref @F.%T.loc4_16.1 (%T.67db0b.1) = name_ref y, %y
// CHECK:STDOUT:     %.loc7_11.1: @F.%T.loc4_16.1 (%T.67db0b.1) = splice_inst %tuple.elem0.loc7 [template = %.loc7_11.4 (constants.%.38eedf.2)]
// CHECK:STDOUT:     %.loc7_11.2: %empty_tuple.type = splice_inst %.loc7_11.5 [template = %.loc7_11.6 (constants.%.1a2)]
// CHECK:STDOUT:     %.loc5_3.2: type = type_of_inst %.loc5_3.6 [template = %.loc5_3.7 (constants.%.75e)]
// CHECK:STDOUT:     %.loc5_3.3: @F.%.loc5_3.7 (%.75e) = splice_inst %.loc5_3.6 [template = %.loc5_3.8 (constants.%.c46)]
// CHECK:STDOUT:     return %.loc7_11.1 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T.67db0b.1) {
// CHECK:STDOUT:   %T.patt.loc4_16.2 => constants.%T.patt.a4c109.1
// CHECK:STDOUT:   %T.loc4_16.1 => constants.%T.67db0b.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d1c4.1
// CHECK:STDOUT:   %x.param_patt.loc4_25.2 => constants.%x.param_patt.91d
// CHECK:STDOUT:   %x.patt.loc4_25.2 => constants.%x.patt.260
// CHECK:STDOUT:   %.loc4_33.1 => constants.%.184347.1
// CHECK:STDOUT:   %return.param_patt.loc4_33.2 => constants.%return.param_patt.41d2d9.1
// CHECK:STDOUT:   %return.patt.loc4_30.2 => constants.%return.patt.b39
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc4_16.2 => constants.%T.patt.a4c109.1
// CHECK:STDOUT:   %T.loc4_16.1 => constants.%i32
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %x.param_patt.loc4_25.2 => constants.%x.param_patt.051
// CHECK:STDOUT:   %x.patt.loc4_25.2 => constants.%x.patt.0f7
// CHECK:STDOUT:   %.loc4_33.1 => constants.%.0b3
// CHECK:STDOUT:   %return.param_patt.loc4_33.2 => constants.%return.param_patt.299
// CHECK:STDOUT:   %return.patt.loc4_30.2 => constants.%return.patt.6fa
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc4 => constants.%complete_type.f8a
// CHECK:STDOUT:   %y.patt.loc5_8.2 => constants.%y.patt.0fd
// CHECK:STDOUT:   %y.var_patt.loc5_3.2 => constants.%y.var_patt.f66
// CHECK:STDOUT:   %DefaultOrUnformed.lookup_impl_witness => constants.%DefaultOrUnformed.impl_witness.6db
// CHECK:STDOUT:   %DefaultOrUnformed.facet.loc5_11.2 => constants.%DefaultOrUnformed.facet.56c
// CHECK:STDOUT:   %Op => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc5_11.6 => constants.%.5ad
// CHECK:STDOUT:   %.loc5_11.7 => constants.%T.as_type.as.DefaultOrUnformed.impl.Op.fb3
// CHECK:STDOUT:   %.loc5_11.8 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc5_11.9 => constants.%i32
// CHECK:STDOUT:   %.loc5_11.10 => <not constant>
// CHECK:STDOUT:   %.loc5_3.4 => constants.%tuple.24243e.1
// CHECK:STDOUT:   %tuple.elem0.loc5 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc5_3.5 => <not constant>
// CHECK:STDOUT:   %.loc6_5.5 => constants.%tuple.24243e.2
// CHECK:STDOUT:   %tuple.elem0.loc6 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc6_5.6 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc6_5.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc6 => constants.%complete_type.782
// CHECK:STDOUT:   %.loc6_5.8 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc6_5.9 => <not constant>
// CHECK:STDOUT:   %.loc6_5.10 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc6_5.11 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc7_11.3 => constants.%tuple.24243e.3
// CHECK:STDOUT:   %tuple.elem0.loc7 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc7_11.4 => <not constant>
// CHECK:STDOUT:   %.loc7_11.5 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc7_11.6 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc5_3.6 => constants.%inst.splice_block.426619.9
// CHECK:STDOUT:   %.loc5_3.7 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc5_3.8 => <not constant>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- alias_constant_through_specific.carbon = $alias_constant_through_specific
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %X: type = class_type @X [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %int_5.708: %i32 = int_value 5 [concrete]
// CHECK:STDOUT:   %C.type: type = parameterized_class_name_type @C [concrete]
// CHECK:STDOUT:   %C.generic: %C.type = struct_value () [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Take.type: type = fn_type @Take [concrete]
// CHECK:STDOUT:   %Take: %Take.type = struct_value () [concrete]
// CHECK:STDOUT:   %Use.type: type = fn_type @Use [concrete]
// CHECK:STDOUT:   %Use: %Use.type = struct_value () [concrete]
// CHECK:STDOUT:   %a.patt: %pattern_type.d94 = value_binding_pattern a [concrete]
// CHECK:STDOUT:   %C.c5c: type = class_type @C, @C(%X) [concrete]
// CHECK:STDOUT:   %AddWith.type.5d6: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.7bd: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.3ed(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.651: %Int.as.AddWith.impl.Op.type.7bd = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.3ca: <witness> = impl_witness imports.%AddWith.impl_witness_table.6b9, @Int.as.AddWith.impl.3ed(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.facet.c3c: %AddWith.type.5d6 = facet_value %i32, (%AddWith.impl_witness.3ca) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.80c: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.c3c) [concrete]
// CHECK:STDOUT:   %.f5a: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.80c, %AddWith.facet.c3c [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.73f: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.3ed(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.2f9: %Int.as.AddWith.impl.Op.type.73f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.1d6: <specific function> = specific_function %Int.as.AddWith.impl.Op.2f9, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.dcfa65.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.efa: @Int.as.AddWith.impl.3ed.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.7bd) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.3ed.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.651)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.6b9 = impl_witness_table (%Core.import_ref.dcfa65.1, %Core.import_ref.efa), @Int.as.AddWith.impl.3ed [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Use.decl: %Use.type = fn_decl @Use [concrete = constants.%Use] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc22 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc22: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc22: Core.Form = init_form %i32.loc22 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Use() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %C.ref.loc23: %C.type = name_ref C, file.%C.decl [concrete = constants.%C.generic]
// CHECK:STDOUT:   %X.ref.loc23: type = name_ref X, file.%X.decl [concrete = constants.%X]
// CHECK:STDOUT:   %C.loc23: type = class_type @C, @C(constants.%X) [concrete = constants.%C.c5c]
// CHECK:STDOUT:   %.loc23: %i32 = specific_constant @C.%A.loc16_9.1, @C(constants.%X) [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %A.ref.loc23: %i32 = name_ref A, %.loc23 [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %i32.loc23: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %a: %i32 = wrapper_binding a, %A.ref.loc23
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %a.patt: %pattern_type.d94 = value_binding_pattern a [concrete = constants.%a.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Take.ref: %Take.type = name_ref Take, file.%Take.decl [concrete = constants.%Take]
// CHECK:STDOUT:   %C.ref.loc24: %C.type = name_ref C, file.%C.decl [concrete = constants.%C.generic]
// CHECK:STDOUT:   %X.ref.loc24: type = name_ref X, file.%X.decl [concrete = constants.%X]
// CHECK:STDOUT:   %C.loc24: type = class_type @C, @C(constants.%X) [concrete = constants.%C.c5c]
// CHECK:STDOUT:   %.loc24_19: %i32 = specific_constant @C.%A.loc16_9.1, @C(constants.%X) [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %A.ref.loc24: %i32 = name_ref A, %.loc24_19 [concrete = constants.%int_5.708]
// CHECK:STDOUT:   %Take.call: init %i32 = call %Take.ref(%A.ref.loc24)
// CHECK:STDOUT:   %a.ref: %i32 = name_ref a, %a
// CHECK:STDOUT:   %impl.elem1: %.f5a = impl_witness_access constants.%AddWith.impl_witness.3ca, element1 [concrete = constants.%Int.as.AddWith.impl.Op.2f9]
// CHECK:STDOUT:   %bound_method.loc24_23.1: <bound method> = bound_method %Take.call, %impl.elem1
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.1d6]
// CHECK:STDOUT:   %bound_method.loc24_23.2: <bound method> = bound_method %Take.call, %specific_fn
// CHECK:STDOUT:   %.loc24_21.1: %i32 = value_of_initializer %Take.call
// CHECK:STDOUT:   %.loc24_21.2: %i32 = converted %Take.call, %.loc24_21.1
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc24_23.2(%.loc24_21.2, %a.ref)
// CHECK:STDOUT:   return %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- template_interface_concrete_self.carbon = $template_interface_concrete_self
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %U.patt.a4c: %pattern_type.e48 = symbolic_binding_pattern U, 0, template [template]
// CHECK:STDOUT:   %U.67d: type = symbolic_binding U, 0, template [template]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %x.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.0f7: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt [concrete]
// CHECK:STDOUT:   %.184347.1: Core.Form = init_form %U.67d [template]
// CHECK:STDOUT:   %pattern_type.51d1c4.1: type = pattern_type %U.67d [template]
// CHECK:STDOUT:   %return.param_patt.41d2d9.1: %pattern_type.51d1c4.1 = out_param_pattern [template]
// CHECK:STDOUT:   %return.patt.b39: %pattern_type.51d1c4.1 = return_slot_pattern %return.param_patt.41d2d9.1, %U.67d [template]
// CHECK:STDOUT:   %Widen.type: type = fn_type @Widen [concrete]
// CHECK:STDOUT:   %Widen: %Widen.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.944: <witness> = require_complete_type %U.67d [template]
// CHECK:STDOUT:   %tuple.type.f7a: type = tuple_type (<instruction>) [concrete]
// CHECK:STDOUT:   %.38e: %U.67d = splice_inst @Widen.%tuple.elem0 [template]
// CHECK:STDOUT:   %.909: %empty_tuple.type = splice_inst @Widen.%.loc5_11.5 [template]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %.baa: Core.Form = init_form %i64 [concrete]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %return.param_patt.e00: %pattern_type.c0e = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.e8c: %pattern_type.c0e = return_slot_pattern %return.param_patt.e00, %i64 [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %complete_type.4a1: <witness> = complete_type_witness %i64.builtin [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.2: type = class_type @Int, @Int(%To) [symbolic]
// CHECK:STDOUT:   %facet_type.82c: type = facet_type <@IntFitsIn, @IntFitsIn(%Int.d4bbe0.2) & @AnyInt> [symbolic]
// CHECK:STDOUT:   %From.c99: %facet_type.82c = symbolic_binding From, 1 [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.type.8cd: type = fn_type @From.as_type.as.ImplicitAs.impl.Convert, @From.as_type.as.ImplicitAs.impl(%To, %From.c99) [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.cd7: %From.as_type.as.ImplicitAs.impl.Convert.type.8cd = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.type.a87: type = fn_type @Int.as.AnyInt.impl.AsInt, @Int.as.AnyInt.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.d70: %Int.as.AnyInt.impl.AsInt.type.a87 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.f5c: type = facet_type <@IntFitsIn, @IntFitsIn(%i64) & @AnyInt> [concrete]
// CHECK:STDOUT:   %custom_witness: <witness> = custom_witness (), @IntFitsIn, @IntFitsIn(%i64) [concrete]
// CHECK:STDOUT:   %AnyInt.impl_witness.fe8: <witness> = impl_witness imports.%AnyInt.impl_witness_table, @Int.as.AnyInt.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value: %facet_type.f5c = facet_value %i32, (%custom_witness, %AnyInt.impl_witness.fe8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.811: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.21c, @From.as_type.as.ImplicitAs.impl(%int_64, %facet_value) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.5a6 = facet_value %i32, (%ImplicitAs.impl_witness.811) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.fc5: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.d44: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.fc5, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.type.f44: type = fn_type @From.as_type.as.ImplicitAs.impl.Convert, @From.as_type.as.ImplicitAs.impl(%int_64, %facet_value) [concrete]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.43a: %From.as_type.as.ImplicitAs.impl.Convert.type.f44 = struct_value () [concrete]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %From.as_type.as.ImplicitAs.impl.Convert.43a, @From.as_type.as.ImplicitAs.impl.Convert(%int_64, %facet_value) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.746: init %i64 = splice_block %From.as_type.as.ImplicitAs.impl.Convert.call {
// CHECK:STDOUT:       %impl.elem0.452: %.d44 = impl_witness_access %ImplicitAs.impl_witness.811, element0 [concrete = %From.as_type.as.ImplicitAs.impl.Convert.43a]
// CHECK:STDOUT:       %bound_method.109: <bound method> = bound_method @Widen.%x.ref, %impl.elem0.452
// CHECK:STDOUT:       %specific_fn: <specific function> = specific_function %impl.elem0.452, @From.as_type.as.ImplicitAs.impl.Convert(%int_64, %facet_value) [concrete = %From.as_type.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:       %bound_method.c13: <bound method> = bound_method @Widen.%x.ref, %specific_fn
// CHECK:STDOUT:       %From.as_type.as.ImplicitAs.impl.Convert.call: init %i64 = call %bound_method.c13(@Widen.%x.ref)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple.242: %tuple.type.f7a = tuple_value (%inst.splice_block.426619.1) [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.6bf: @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert.type (%From.as_type.as.ImplicitAs.impl.Convert.type.8cd) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert (constants.%From.as_type.as.ImplicitAs.impl.Convert.cd7)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.21c = impl_witness_table (%Core.import_ref.6bf), @From.as_type.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.47b: Core.IntLiteral = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%N (constants.%N)]
// CHECK:STDOUT:   %Core.import_ref.115: @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt.type (%Int.as.AnyInt.impl.AsInt.type.a87) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt (constants.%Int.as.AnyInt.impl.AsInt.d70)]
// CHECK:STDOUT:   %AnyInt.impl_witness_table = impl_witness_table (%Core.import_ref.47b, %Core.import_ref.115), @Int.as.AnyInt.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Widen.decl: %Widen.type = fn_decl @Widen [concrete = constants.%Widen] {
// CHECK:STDOUT:     %U.patt.loc4_20.1: %pattern_type.e48 = symbolic_binding_pattern U, 0, template [template = %U.patt.loc4_20.2 (constants.%U.patt.a4c)]
// CHECK:STDOUT:     %x.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%x.param_patt]
// CHECK:STDOUT:     %x.patt: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt [concrete = constants.%x.patt.0f7]
// CHECK:STDOUT:     %return.param_patt.loc4_39.1: @Widen.%pattern_type (%pattern_type.51d1c4.1) = out_param_pattern [template = %return.param_patt.loc4_39.2 (constants.%return.param_patt.41d2d9.1)]
// CHECK:STDOUT:     %return.patt.loc4_36.1: @Widen.%pattern_type (%pattern_type.51d1c4.1) = return_slot_pattern %return.param_patt.loc4_39.1, %U.ref [template = %return.patt.loc4_36.2 (constants.%return.patt.b39)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %U.ref: type = name_ref U, %U.loc4_20.2 [template = %U.loc4_20.1 (constants.%U.67d)]
// CHECK:STDOUT:     %.loc4_39.2: Core.Form = init_form %U.ref [template = %.loc4_39.1 (constants.%.184347.1)]
// CHECK:STDOUT:     %.loc4_22.1: type = splice_block %.loc4_22.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc4_22.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %U.loc4_20.2: type = symbolic_binding U, 0, template [template = %U.loc4_20.1 (constants.%U.67d)]
// CHECK:STDOUT:     %x.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %x: %i32 = wrapper_binding x, %x.param
// CHECK:STDOUT:     %return.param: ref @Widen.%U.loc4_20.1 (%U.67d) = out_param call_param1
// CHECK:STDOUT:     %return: ref @Widen.%U.loc4_20.1 (%U.67d) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Widen(%U.loc4_20.2: type) {
// CHECK:STDOUT:   %U.patt.loc4_20.2: %pattern_type.e48 = symbolic_binding_pattern U, 0, template [template = %U.patt.loc4_20.2 (constants.%U.patt.a4c)]
// CHECK:STDOUT:   %U.loc4_20.1: type = symbolic_binding U, 0, template [template = %U.loc4_20.1 (constants.%U.67d)]
// CHECK:STDOUT:   %.loc4_39.1: Core.Form = init_form %U.loc4_20.1 [template = %.loc4_39.1 (constants.%.184347.1)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %U.loc4_20.1 [template = %pattern_type (constants.%pattern_type.51d1c4.1)]
// CHECK:STDOUT:   %return.param_patt.loc4_39.2: @Widen.%pattern_type (%pattern_type.51d1c4.1) = out_param_pattern [template = %return.param_patt.loc4_39.2 (constants.%return.param_patt.41d2d9.1)]
// CHECK:STDOUT:   %return.patt.loc4_36.2: @Widen.%pattern_type (%pattern_type.51d1c4.1) = return_slot_pattern %return.param_patt.loc4_39.2, %U.loc4_20.1 [template = %return.patt.loc4_36.2 (constants.%return.patt.b39)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %U.loc4_20.1 [template = %require_complete (constants.%require_complete.944)]
// CHECK:STDOUT:   %.loc5_11.3: %tuple.type.f7a = initialize_action %x.ref, %U.loc4_20.1, %return.param, none, false [template]
// CHECK:STDOUT:   %tuple.elem0: <instruction> = tuple_access %.loc5_11.3, element0 [template]
// CHECK:STDOUT:   %.loc5_11.4: @Widen.%U.loc4_20.1 (%U.67d) = splice_inst %tuple.elem0 [template = %.loc5_11.4 (constants.%.38e)]
// CHECK:STDOUT:   %.loc5_11.5: <instruction> = destroy_temporaries_action (%.loc5_11.3), invalid [template]
// CHECK:STDOUT:   %.loc5_11.6: %empty_tuple.type = splice_inst %.loc5_11.5 [template = %.loc5_11.6 (constants.%.909)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: %i32) -> out %return.param: @Widen.%U.loc4_20.1 (%U.67d) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref: %i32 = name_ref x, %x
// CHECK:STDOUT:     %.loc5_11.1: @Widen.%U.loc4_20.1 (%U.67d) = splice_inst %tuple.elem0 [template = %.loc5_11.4 (constants.%.38e)]
// CHECK:STDOUT:     %.loc5_11.2: %empty_tuple.type = splice_inst %.loc5_11.5 [template = %.loc5_11.6 (constants.%.909)]
// CHECK:STDOUT:     return %.loc5_11.1 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Widen(constants.%U.67d) {
// CHECK:STDOUT:   %U.patt.loc4_20.2 => constants.%U.patt.a4c
// CHECK:STDOUT:   %U.loc4_20.1 => constants.%U.67d
// CHECK:STDOUT:   %.loc4_39.1 => constants.%.184347.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d1c4.1
// CHECK:STDOUT:   %return.param_patt.loc4_39.2 => constants.%return.param_patt.41d2d9.1
// CHECK:STDOUT:   %return.patt.loc4_36.2 => constants.%return.patt.b39
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Widen(constants.%i64) {
// CHECK:STDOUT:   %U.patt.loc4_20.2 => constants.%U.patt.a4c
// CHECK:STDOUT:   %U.loc4_20.1 => constants.%i64
// CHECK:STDOUT:   %.loc4_39.1 => constants.%.baa
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.c0e
// CHECK:STDOUT:   %return.param_patt.loc4_39.2 => constants.%return.param_patt.e00
// CHECK:STDOUT:   %return.patt.loc4_36.2 => constants.%return.patt.e8c
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.4a1
// CHECK:STDOUT:   %.loc5_11.3 => constants.%tuple.242
// CHECK:STDOUT:   %tuple.elem0 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc5_11.4 => <not constant>
// CHECK:STDOUT:   %.loc5_11.5 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc5_11.6 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- template_interface_final_impl.carbon = $template_interface_final_impl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %Tag.type.9ab: type = generic_interface_type @Tag [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Tag.generic: %Tag.type.9ab = struct_value () [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %U.patt.a4c: %pattern_type.e48 = symbolic_binding_pattern U, 0, template [template]
// CHECK:STDOUT:   %U.67d: type = symbolic_binding U, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d1c4.3: type = pattern_type %U.67d [template]
// CHECK:STDOUT:   %u.param_patt.684: %pattern_type.51d1c4.3 = value_param_pattern [template]
// CHECK:STDOUT:   %u.patt.760: %pattern_type.51d1c4.3 = wrapper_binding_pattern u, %u.param_patt.684 [template]
// CHECK:STDOUT:   %Get.type: type = fn_type @Get [concrete]
// CHECK:STDOUT:   %Get: %Get.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.944: <witness> = require_complete_type %U.67d [template]
// CHECK:STDOUT:   %.813: type = type_of_inst @Get.%.loc12_23.4 [template]
// CHECK:STDOUT:   %.84f: %.813 = splice_inst @Get.%.loc12_23.4 [template]
// CHECK:STDOUT:   %.942: type = splice_inst @Get.%.loc12_23.7 [template]
// CHECK:STDOUT:   %require_complete.a9b: <witness> = require_complete_type %.942 [template]
// CHECK:STDOUT:   %.622: %.942 = splice_inst @Get.%.loc12_15.2 [template]
// CHECK:STDOUT:   %.80a: type = type_of_inst @Get.%Id [template]
// CHECK:STDOUT:   %.cfe: %.80a = splice_inst @Get.%Id [template]
// CHECK:STDOUT:   %.bbc18: type = type_of_inst @Get.%.loc12_29.3 [template]
// CHECK:STDOUT:   %.6a3: %.bbc18 = splice_inst @Get.%.loc12_29.3 [template]
// CHECK:STDOUT:   %.25d: %i32 = splice_inst @Get.%.loc12_30.3 [template]
// CHECK:STDOUT:   %.d66: %empty_tuple.type = splice_inst @Get.%.loc12_30.5 [template]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %u.param_patt.56f: %pattern_type.831 = value_param_pattern [concrete]
// CHECK:STDOUT:   %u.patt.0d7: %pattern_type.831 = wrapper_binding_pattern u, %u.param_patt.56f [concrete]
// CHECK:STDOUT:   %complete_type.127: <witness> = complete_type_witness bool [concrete]
// CHECK:STDOUT:   %Tag.type.7cdfa8.1: type = facet_type <@Tag, @Tag(bool)> [concrete]
// CHECK:STDOUT:   %inst.facet_type: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %Tag.type.7cdfa8.2: type = facet_type <@Tag, @Tag(bool)> [concrete = %Tag.type.7cdfa8.1]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.6fd: type = splice_block %Tag.type.7cdfa8.1 [concrete = %Tag.type.7cdfa8.1] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Tag.assoc_type.e74: type = assoc_entity_type @Tag, @Tag(bool) [concrete]
// CHECK:STDOUT:   %assoc0.ab3: %Tag.assoc_type.e74 = assoc_entity element0, @Tag.WithSelf.%Tag.WithSelf.Id.decl [concrete]
// CHECK:STDOUT:   %complete_type.c83: <witness> = complete_type_witness %Tag.type.7cdfa8.1 [concrete]
// CHECK:STDOUT:   %Tag.impl_witness.e9b: <witness> = impl_witness @i32.as.Tag.impl.%Tag.impl_witness_table, @i32.as.Tag.impl(bool) [concrete]
// CHECK:STDOUT:   %Tag.facet.3e28bf.1: %Tag.type.7cdfa8.1 = facet_value %i32, (%Tag.impl_witness.e9b) [concrete]
// CHECK:STDOUT:   %inst.facet_value: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %Tag.facet.3e28bf.2: %Tag.type.7cdfa8.1 = facet_value %i32, (%Tag.impl_witness.e9b) [concrete = %Tag.facet.3e28bf.1]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Tag.WithSelf.Id.type.b1e: type = fn_type @Tag.WithSelf.Id, @Tag.WithSelf(bool, %Tag.facet.3e28bf.1) [concrete]
// CHECK:STDOUT:   %.3c7: type = fn_type_with_self_type %Tag.WithSelf.Id.type.b1e, %Tag.facet.3e28bf.1 [concrete]
// CHECK:STDOUT:   %i32.as.Tag.impl.Id.type.160: type = fn_type @i32.as.Tag.impl.Id, @i32.as.Tag.impl(bool) [concrete]
// CHECK:STDOUT:   %i32.as.Tag.impl.Id.714: %i32.as.Tag.impl.Id.type.160 = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.914: %.3c7 = splice_block %impl.elem0.78b [concrete = %i32.as.Tag.impl.Id.714] {
// CHECK:STDOUT:       %as_type: type = facet_access_type %Tag.facet.3e28bf.1 [concrete = %i32]
// CHECK:STDOUT:       %.02f: type = converted %Tag.facet.3e28bf.1, %as_type [concrete = %i32]
// CHECK:STDOUT:       %.02a: %Tag.assoc_type.e74 = specific_constant @Tag.WithSelf.%assoc0.loc4_17.1, @Tag.WithSelf(bool, %Tag.facet.3e28bf.1) [concrete = %assoc0.ab3]
// CHECK:STDOUT:       %Id.ref: %Tag.assoc_type.e74 = name_ref Id, %.02a [concrete = %assoc0.ab3]
// CHECK:STDOUT:       %impl.elem0.78b: %.3c7 = impl_witness_access %Tag.impl_witness.e9b, element0 [concrete = %i32.as.Tag.impl.Id.714]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.27f: init %i32 = splice_block %i32.as.Tag.impl.Id.call {
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %i32.as.Tag.impl.Id.call: init %i32 = call %i32.as.Tag.impl.Id.specific_fn.6cdb0a.2()
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.63b: init %i32 = splice_block %.27f {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Get.decl: %Get.type = fn_decl @Get [concrete = constants.%Get] {
// CHECK:STDOUT:     %U.patt.loc11_18.1: %pattern_type.e48 = symbolic_binding_pattern U, 0, template [template = %U.patt.loc11_18.2 (constants.%U.patt.a4c)]
// CHECK:STDOUT:     %u.param_patt.loc11_34.1: @Get.%pattern_type (%pattern_type.51d1c4.3) = value_param_pattern [template = %u.param_patt.loc11_34.2 (constants.%u.param_patt.684)]
// CHECK:STDOUT:     %u.patt.loc11_34.1: @Get.%pattern_type (%pattern_type.51d1c4.3) = wrapper_binding_pattern u, %u.param_patt.loc11_34.1 [template = %u.patt.loc11_34.2 (constants.%u.patt.760)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc11 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc11: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc11_42: Core.Form = init_form %i32.loc11 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %.loc11_20.1: type = splice_block %.loc11_20.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc11_20.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %U.loc11_18.2: type = symbolic_binding U, 0, template [template = %U.loc11_18.1 (constants.%U.67d)]
// CHECK:STDOUT:     %u.param: @Get.%U.loc11_18.1 (%U.67d) = value_param call_param0
// CHECK:STDOUT:     %U.ref.loc11: type = name_ref U, %U.loc11_18.2 [template = %U.loc11_18.1 (constants.%U.67d)]
// CHECK:STDOUT:     %u: @Get.%U.loc11_18.1 (%U.67d) = wrapper_binding u, %u.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Get(%U.loc11_18.2: type) {
// CHECK:STDOUT:   %U.patt.loc11_18.2: %pattern_type.e48 = symbolic_binding_pattern U, 0, template [template = %U.patt.loc11_18.2 (constants.%U.patt.a4c)]
// CHECK:STDOUT:   %U.loc11_18.1: type = symbolic_binding U, 0, template [template = %U.loc11_18.1 (constants.%U.67d)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %U.loc11_18.1 [template = %pattern_type (constants.%pattern_type.51d1c4.3)]
// CHECK:STDOUT:   %u.param_patt.loc11_34.2: @Get.%pattern_type (%pattern_type.51d1c4.3) = value_param_pattern [template = %u.param_patt.loc11_34.2 (constants.%u.param_patt.684)]
// CHECK:STDOUT:   %u.patt.loc11_34.2: @Get.%pattern_type (%pattern_type.51d1c4.3) = wrapper_binding_pattern u, %u.param_patt.loc11_34.2 [template = %u.patt.loc11_34.2 (constants.%u.patt.760)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc11: <witness> = require_complete_type %U.loc11_18.1 [template = %require_complete.loc11 (constants.%require_complete.944)]
// CHECK:STDOUT:   %.loc12_23.4: <instruction> = call_action (%Tag.ref, %U.ref.loc12), false [template]
// CHECK:STDOUT:   %.loc12_23.5: type = type_of_inst %.loc12_23.4 [template = %.loc12_23.5 (constants.%.813)]
// CHECK:STDOUT:   %.loc12_23.6: @Get.%.loc12_23.5 (%.813) = splice_inst %.loc12_23.4 [template = %.loc12_23.6 (constants.%.84f)]
// CHECK:STDOUT:   %.loc12_23.7: <instruction> = convert_to_value_action %.loc12_23.2, type [template]
// CHECK:STDOUT:   %.loc12_23.8: type = splice_inst %.loc12_23.7 [template = %.loc12_23.8 (constants.%.942)]
// CHECK:STDOUT:   %require_complete.loc12: <witness> = require_complete_type %.loc12_23.8 [template = %require_complete.loc12 (constants.%require_complete.a9b)]
// CHECK:STDOUT:   %.loc12_15.2: <instruction> = convert_action %i32.loc12, %.loc12_23.8, element7 [template]
// CHECK:STDOUT:   %.loc12_15.3: @Get.%.loc12_23.8 (%.942) = splice_inst %.loc12_15.2 [template = %.loc12_15.3 (constants.%.622)]
// CHECK:STDOUT:   %Id: <instruction> = access_member_action %.loc12_15.1, Id [template]
// CHECK:STDOUT:   %.loc12_25.3: type = type_of_inst %Id [template = %.loc12_25.3 (constants.%.80a)]
// CHECK:STDOUT:   %.loc12_25.4: @Get.%.loc12_25.3 (%.80a) = splice_inst %Id [template = %.loc12_25.4 (constants.%.cfe)]
// CHECK:STDOUT:   %.loc12_29.3: <instruction> = call_action (%.loc12_25.2), false [template]
// CHECK:STDOUT:   %.loc12_29.4: type = type_of_inst %.loc12_29.3 [template = %.loc12_29.4 (constants.%.bbc18)]
// CHECK:STDOUT:   %.loc12_29.5: @Get.%.loc12_29.4 (%.bbc18) = splice_inst %.loc12_29.3 [template = %.loc12_29.5 (constants.%.6a3)]
// CHECK:STDOUT:   %.loc12_30.3: <instruction> = convert_action %.loc12_29.2, constants.%i32, element10 [template]
// CHECK:STDOUT:   %.loc12_30.4: %i32 = splice_inst %.loc12_30.3 [template = %.loc12_30.4 (constants.%.25d)]
// CHECK:STDOUT:   %.loc12_30.5: <instruction> = destroy_temporaries_action (%.loc12_30.3, %.loc12_29.3, %Id, %.loc12_15.2, %.loc12_23.4), invalid [template]
// CHECK:STDOUT:   %.loc12_30.6: %empty_tuple.type = splice_inst %.loc12_30.5 [template = %.loc12_30.6 (constants.%.d66)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%u.param: @Get.%U.loc11_18.1 (%U.67d)) -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %i32.loc12: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %Tag.ref: %Tag.type.9ab = name_ref Tag, file.%Tag.decl [concrete = constants.%Tag.generic]
// CHECK:STDOUT:     %U.ref.loc12: type = name_ref U, %U.loc11_18.2 [template = %U.loc11_18.1 (constants.%U.67d)]
// CHECK:STDOUT:     %.loc12_23.1: type = type_of_inst %.loc12_23.4 [template = %.loc12_23.5 (constants.%.813)]
// CHECK:STDOUT:     %.loc12_23.2: @Get.%.loc12_23.5 (%.813) = splice_inst %.loc12_23.4 [template = %.loc12_23.6 (constants.%.84f)]
// CHECK:STDOUT:     %.loc12_23.3: type = splice_inst %.loc12_23.7 [template = %.loc12_23.8 (constants.%.942)]
// CHECK:STDOUT:     %.loc12_15.1: @Get.%.loc12_23.8 (%.942) = splice_inst %.loc12_15.2 [template = %.loc12_15.3 (constants.%.622)]
// CHECK:STDOUT:     %.loc12_25.1: type = type_of_inst %Id [template = %.loc12_25.3 (constants.%.80a)]
// CHECK:STDOUT:     %.loc12_25.2: @Get.%.loc12_25.3 (%.80a) = splice_inst %Id [template = %.loc12_25.4 (constants.%.cfe)]
// CHECK:STDOUT:     %.loc12_29.1: type = type_of_inst %.loc12_29.3 [template = %.loc12_29.4 (constants.%.bbc18)]
// CHECK:STDOUT:     %.loc12_29.2: @Get.%.loc12_29.4 (%.bbc18) = splice_inst %.loc12_29.3 [template = %.loc12_29.5 (constants.%.6a3)]
// CHECK:STDOUT:     %.loc12_30.1: %i32 = splice_inst %.loc12_30.3 [template = %.loc12_30.4 (constants.%.25d)]
// CHECK:STDOUT:     %.loc12_30.2: %empty_tuple.type = splice_inst %.loc12_30.5 [template = %.loc12_30.6 (constants.%.d66)]
// CHECK:STDOUT:     return %.loc12_30.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Get(constants.%U.67d) {
// CHECK:STDOUT:   %U.patt.loc11_18.2 => constants.%U.patt.a4c
// CHECK:STDOUT:   %U.loc11_18.1 => constants.%U.67d
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d1c4.3
// CHECK:STDOUT:   %u.param_patt.loc11_34.2 => constants.%u.param_patt.684
// CHECK:STDOUT:   %u.patt.loc11_34.2 => constants.%u.patt.760
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Get(bool) {
// CHECK:STDOUT:   %U.patt.loc11_18.2 => constants.%U.patt.a4c
// CHECK:STDOUT:   %U.loc11_18.1 => bool
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.831
// CHECK:STDOUT:   %u.param_patt.loc11_34.2 => constants.%u.param_patt.56f
// CHECK:STDOUT:   %u.patt.loc11_34.2 => constants.%u.patt.0d7
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc11 => constants.%complete_type.127
// CHECK:STDOUT:   %.loc12_23.4 => constants.%inst.facet_type
// CHECK:STDOUT:   %.loc12_23.5 => type
// CHECK:STDOUT:   %.loc12_23.6 => constants.%Tag.type.7cdfa8.1
// CHECK:STDOUT:   %.loc12_23.7 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc12_23.8 => constants.%Tag.type.7cdfa8.1
// CHECK:STDOUT:   %require_complete.loc12 => constants.%complete_type.c83
// CHECK:STDOUT:   %.loc12_15.2 => constants.%inst.facet_value
// CHECK:STDOUT:   %.loc12_15.3 => constants.%Tag.facet.3e28bf.1
// CHECK:STDOUT:   %Id => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc12_25.3 => constants.%.3c7
// CHECK:STDOUT:   %.loc12_25.4 => constants.%i32.as.Tag.impl.Id.714
// CHECK:STDOUT:   %.loc12_29.3 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc12_29.4 => constants.%i32
// CHECK:STDOUT:   %.loc12_29.5 => <not constant>
// CHECK:STDOUT:   %.loc12_30.3 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc12_30.4 => <not constant>
// CHECK:STDOUT:   %.loc12_30.5 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc12_30.6 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
