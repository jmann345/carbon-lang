// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/convert.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/convert.carbon

// --- convert.carbon

library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn F[template T: type](x: T) -> i32 {
  let n: i32 = x;
  return n;
}
//@dump-sem-ir-end

fn Test1(n: i32) -> i32 {
  return F(n);
}

class C {
  var n: i32;
  impl as Core.ImplicitAs(i32) {
    fn Convert(self) -> i32 { return self.n; }
  }
}

fn Test2(c: C) -> i32 {
  return F(c);
}

// --- fail_cannot_convert.carbon

library "[[@TEST_NAME]]";

fn F[template T: type](x: T) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_cannot_convert.carbon:[[@LINE+12]]:16
  // CHECK:STDERR: ->     │   let n: i32 = x;
  // CHECK:STDERR:        ·                ┳
  // CHECK:STDERR:        ·                ┗━━┫ error: cannot implicitly convert expression of type `D` to
  // CHECK:STDERR:        ·                   ┃        `i32`
  // CHECK:STDERR:        ·                   ┃        [ConversionFailure]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   return F(d);
  // CHECK:STDERR:        ·          ┬
  // CHECK:STDERR:        ·          ╰──┤ in monomorphization of `F(D)` here [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let n: i32 = x;
  return n;
}

class D {}

fn Test(d: D) -> i32 {
  return F(d);
}

// --- initialize_dependent_target_from_literal.carbon

library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn F(template T: type) {
  var unused w: T = 0;
}
//@dump-sem-ir-end

fn G() {
  F(i32);
}

// --- initialize_primitive.carbon

library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn F[template T: type](x: T) {
  var unused w: i32 = x;
}
//@dump-sem-ir-end

fn G() {
  F(0 as i32);
}

// --- initialize_from_tuple.carbon

library "[[@TEST_NAME]]";

class X {}
fn Make() -> X;

//@dump-sem-ir-begin
fn F(template T: type) {
  var unused w: T = (Make(), Make(), Make());
}
//@dump-sem-ir-end

class Y {}

impl (X, X, X) as Core.ImplicitAs(Y) {
  fn Convert(unused self: (X, X, X)) -> Y { return {}; }
}

fn G() {
  F((X, X, X));

  F(array(X, 3));

  F(Y);
}

// --- initialize_from_nested_literal.carbon

library "[[@TEST_NAME]]";

class X {}
fn Make() -> X;

//@dump-sem-ir-begin
fn F(template T: type) {
  var unused w: T = ({.a = Make(), .b = Make()}, Make());
}
//@dump-sem-ir-end

class Y {
  impl X as Core.ImplicitAs(Y) {
    fn Convert(self: X) -> Y;
  }
}

class Z {
  var a: X;
  var b: Y;
}

fn G() {
  F(({.a: X, .b: X}, X));

  F(({.a: Y, .b: Y}, Y));

  F((Z, Y));
}

// --- as.carbon

library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn AsI32[template T: type](x: T) -> i32 {
  return x as i32;
}
//@dump-sem-ir-end

fn Test1(n: i32) {
  let _: i32 = AsI32(n);
}

class C {
  var n: i32;
  impl as Core.As(i32) {
    fn Convert(self) -> i32 { return self.n; }
  }
}

fn Test2(c: C) {
  let _: i32 = AsI32(c);
}

// --- fail_cannot_as.carbon

library "[[@TEST_NAME]]";

fn AsI32[template T: type](x: T) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_cannot_as.carbon:[[@LINE+12]]:10
  // CHECK:STDERR: ->     │   return x as i32;
  // CHECK:STDERR:        ·          ━━━┳━━━━
  // CHECK:STDERR:        ·             ┗━━┫ error: cannot convert expression of type `D` to `i32` with `as`
  // CHECK:STDERR:        ·                ┃        [ConversionFailure]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   let _: i32 = AsI32(d);
  // CHECK:STDERR:        ·                ──┬──
  // CHECK:STDERR:        ·                  ╰──┤ in monomorphization of `AsI32(D)` here
  // CHECK:STDERR:        ·                     │ [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return x as i32;
}

class D {}

fn Test(d: D) {
  let _: i32 = AsI32(d);
}

// --- as_type.carbon

library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn AsType[template T: type](x: T, template U: type) {
  let _: U = x as U;
}
//@dump-sem-ir-end

fn Test1(n: i32) {
  AsType(n, i32);
}

class C {
  var n: i32;
  impl as Core.As(i32) {
    fn Convert(self) -> i32 { return self.n; }
  }
}

fn Test2(c: C) {
  AsType(c, i32);
}

// --- fail_cannot_as_type.carbon

library "[[@TEST_NAME]]";

fn AsType[template T: type](x: T, template U: type) {
  // CHECK:STDERR:        ╭─┤ fail_cannot_as_type.carbon:[[@LINE+12]]:14
  // CHECK:STDERR: ->     │   let _: U = x as U;
  // CHECK:STDERR:        ·              ┳━━━━━
  // CHECK:STDERR:        ·              ┗━━┫ error: cannot convert expression of type `D` to `i32` with
  // CHECK:STDERR:        ·                 ┃        `as`
  // CHECK:STDERR:        ·                 ┃        [ConversionFailure]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   AsType(d, i32);
  // CHECK:STDERR:        ·   ───┬──
  // CHECK:STDERR:        ·      ╰──┤ in monomorphization of `AsType(D, i32)` here [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let _: U = x as U;
}

class D {}

fn Test(d: D) {
  AsType(d, i32);
}

// --- splice_inst_storage_arg.carbon

library "[[@TEST_NAME]]";

class B {
  fn MakeB() -> B {
    return {};
  }
}

class A(template T: type) {
  //@dump-sem-ir-begin
  fn MakeA() -> A(T) {
    return {.field = T.MakeB()};
  }
  //@dump-sem-ir-end

  var field: T;
}

fn F() {
  //@dump-sem-ir-begin
  A(B).MakeA();
  //@dump-sem-ir-end
}

// --- initialize_from_template_method_call.carbon

library "[[@TEST_NAME]]";

class B {
  fn MakeB() -> B {
    return {};
  }
}

//@dump-sem-ir-begin
class A {
  var field: B;
}

fn MakeA(template T: type) -> A {
   return {
     .field = T.MakeB(),
   };
}

fn Run() {
  MakeA(B);
}
//@dump-sem-ir-end


// --- fail_as_aggregate_shape.carbon

library "[[@TEST_NAME]]";

// A conversion of `x as` an aggregate is deferred to each instantiation, but its
// result's shape is checked here, where the template is defined.
fn WrongField[template T: type](x: T) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_as_aggregate_shape.carbon:[[@LINE+10]]:31
  // CHECK:STDERR: ->     │   let s: {.a: i32, .c: i32} = x as {.a: i32, .b: i32};
  // CHECK:STDERR:        ·                               ┳━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                               ┗━━┫ error: cannot convert from struct type
  // CHECK:STDERR:        ·                                  ┃        `{.a: i32, .b: i32}` to
  // CHECK:STDERR:        ·                                  ┃        `{.a: i32, .c: i32}`: unexpected field
  // CHECK:STDERR:        ·                                  ┃        `b` in source type
  // CHECK:STDERR:        ·                                  ┃        [StructInitUnexpectedFieldInConversion]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let s: {.a: i32, .c: i32} = x as {.a: i32, .b: i32};
  return s.a;
}

fn WrongCount[template T: type](x: T) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_as_aggregate_shape.carbon:[[@LINE+8]]:28
  // CHECK:STDERR: ->     │   let t: (i32, i32, i32) = x as (i32, i32);
  // CHECK:STDERR:        ·                            ┳━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·                            ┗━━┫ error: cannot initialize tuple of 3 elements
  // CHECK:STDERR:        ·                               ┃        from tuple with 2 elements
  // CHECK:STDERR:        ·                               ┃        [TupleInitElementCountMismatch]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  let t: (i32, i32, i32) = x as (i32, i32);
  return t.0;
}

// CHECK:STDOUT: --- convert.carbon = $convert
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66dc0.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.d9fe7a.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.e6836e.1: type = pattern_type %T.d9fe7a.1 [template]
// CHECK:STDOUT:   %x.param_patt.488: %pattern_type.e6836e.1 = value_param_pattern [template]
// CHECK:STDOUT:   %x.patt.c5e: %pattern_type.e6836e.1 = wrapper_binding_pattern x, %x.param_patt.488 [template]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.4b7: <witness> = require_complete_type %T.d9fe7a.1 [template]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %n.patt.1b2: %pattern_type.d94 = value_binding_pattern n [concrete]
// CHECK:STDOUT:   %.232: %i32 = splice_inst @F.%.loc6_16.3 [template]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %.73b: %empty_tuple.type = splice_inst @F.%.loc6_16.5 [template]
// CHECK:STDOUT:   %x.param_patt.051: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.0f7: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt.051 [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.0e3: <witness> = impl_witness @C.as.ImplicitAs.impl.%ImplicitAs.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.98b: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %C.as.ImplicitAs.impl.Convert.type: type = fn_type @C.as.ImplicitAs.impl.Convert [concrete]
// CHECK:STDOUT:   %C.as.ImplicitAs.impl.Convert: %C.as.ImplicitAs.impl.Convert.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value %C, (%ImplicitAs.impl_witness.0e3) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.1db: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %struct_type.n: type = struct_type {.n: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.31e: <witness> = complete_type_witness %struct_type.n [concrete]
// CHECK:STDOUT:   %x.param_patt.0f9: %pattern_type.98b = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.953: %pattern_type.98b = wrapper_binding_pattern x, %x.param_patt.0f9 [concrete]
// CHECK:STDOUT:   %inst.specific_inst: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.8aa: %i32 = specific_inst @F.%x.ref, @F(%i32)
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.707: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.1db, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.854: %i32 = splice_block %.6ee {
// CHECK:STDOUT:       %.a37: %C = specific_inst @F.%x.ref, @F(%C)
// CHECK:STDOUT:       %impl.elem0.eff: %.707 = impl_witness_access %ImplicitAs.impl_witness.0e3, element0 [concrete = %C.as.ImplicitAs.impl.Convert]
// CHECK:STDOUT:       %bound_method: <bound method> = bound_method %.a37, %impl.elem0.eff
// CHECK:STDOUT:       %C.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method(%.a37)
// CHECK:STDOUT:       %.6ee: %i32 = value_of_initializer %C.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %T.patt.loc5_16.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc5_16.2 (constants.%T.patt.f66dc0.1)]
// CHECK:STDOUT:     %x.param_patt.loc5_25.1: @F.%pattern_type (%pattern_type.e6836e.1) = value_param_pattern [template = %x.param_patt.loc5_25.2 (constants.%x.param_patt.488)]
// CHECK:STDOUT:     %x.patt.loc5_25.1: @F.%pattern_type (%pattern_type.e6836e.1) = wrapper_binding_pattern x, %x.param_patt.loc5_25.1 [template = %x.patt.loc5_25.2 (constants.%x.patt.c5e)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc5 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc5: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc5_33: Core.Form = init_form %i32.loc5 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %.loc5_18.1: type = splice_block %.loc5_18.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc5_18.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc5_16.2: type = symbolic_binding T, 0, template [template = %T.loc5_16.1 (constants.%T.d9fe7a.1)]
// CHECK:STDOUT:     %x.param: @F.%T.loc5_16.1 (%T.d9fe7a.1) = value_param call_param0
// CHECK:STDOUT:     %T.ref: type = name_ref T, %T.loc5_16.2 [template = %T.loc5_16.1 (constants.%T.d9fe7a.1)]
// CHECK:STDOUT:     %x: @F.%T.loc5_16.1 (%T.d9fe7a.1) = wrapper_binding x, %x.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%T.loc5_16.2: type) {
// CHECK:STDOUT:   %T.patt.loc5_16.2: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc5_16.2 (constants.%T.patt.f66dc0.1)]
// CHECK:STDOUT:   %T.loc5_16.1: type = symbolic_binding T, 0, template [template = %T.loc5_16.1 (constants.%T.d9fe7a.1)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc5_16.1 [template = %pattern_type (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %x.param_patt.loc5_25.2: @F.%pattern_type (%pattern_type.e6836e.1) = value_param_pattern [template = %x.param_patt.loc5_25.2 (constants.%x.param_patt.488)]
// CHECK:STDOUT:   %x.patt.loc5_25.2: @F.%pattern_type (%pattern_type.e6836e.1) = wrapper_binding_pattern x, %x.param_patt.loc5_25.2 [template = %x.patt.loc5_25.2 (constants.%x.patt.c5e)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %T.loc5_16.1 [template = %require_complete (constants.%require_complete.4b7)]
// CHECK:STDOUT:   %.loc6_16.3: <instruction> = convert_to_value_action %x.ref, constants.%i32 [template]
// CHECK:STDOUT:   %.loc6_16.4: %i32 = splice_inst %.loc6_16.3 [template = %.loc6_16.4 (constants.%.232)]
// CHECK:STDOUT:   %.loc6_16.5: <instruction> = destroy_temporaries_action (%.loc6_16.3), invalid [template]
// CHECK:STDOUT:   %.loc6_16.6: %empty_tuple.type = splice_inst %.loc6_16.5 [template = %.loc6_16.6 (constants.%.73b)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @F.%T.loc5_16.1 (%T.d9fe7a.1)) -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref: @F.%T.loc5_16.1 (%T.d9fe7a.1) = name_ref x, %x
// CHECK:STDOUT:     %.loc6_16.1: %i32 = splice_inst %.loc6_16.3 [template = %.loc6_16.4 (constants.%.232)]
// CHECK:STDOUT:     %i32.loc6: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %n: %i32 = wrapper_binding n, %.loc6_16.1
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %n.patt: %pattern_type.d94 = value_binding_pattern n [concrete = constants.%n.patt.1b2]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %n.ref: %i32 = name_ref n, %n
// CHECK:STDOUT:     %impl.elem0: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:     %bound_method.loc7_10.1: <bound method> = bound_method %n.ref, %impl.elem0
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc7_10.2: <bound method> = bound_method %n.ref, %specific_fn
// CHECK:STDOUT:     %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc7_10.2(%n.ref)
// CHECK:STDOUT:     %.loc6_16.2: %empty_tuple.type = splice_inst %.loc6_16.5 [template = %.loc6_16.6 (constants.%.73b)]
// CHECK:STDOUT:     return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T.d9fe7a.1) {
// CHECK:STDOUT:   %T.patt.loc5_16.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc5_16.1 => constants.%T.d9fe7a.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e6836e.1
// CHECK:STDOUT:   %x.param_patt.loc5_25.2 => constants.%x.param_patt.488
// CHECK:STDOUT:   %x.patt.loc5_25.2 => constants.%x.patt.c5e
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc5_16.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc5_16.1 => constants.%i32
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %x.param_patt.loc5_25.2 => constants.%x.param_patt.051
// CHECK:STDOUT:   %x.patt.loc5_25.2 => constants.%x.patt.0f7
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.f8a
// CHECK:STDOUT:   %.loc6_16.3 => constants.%inst.specific_inst
// CHECK:STDOUT:   %.loc6_16.4 => <not constant>
// CHECK:STDOUT:   %.loc6_16.5 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc6_16.6 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc5_16.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc5_16.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.98b
// CHECK:STDOUT:   %x.param_patt.loc5_25.2 => constants.%x.param_patt.0f9
// CHECK:STDOUT:   %x.patt.loc5_25.2 => constants.%x.patt.953
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.31e
// CHECK:STDOUT:   %.loc6_16.3 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc6_16.4 => <not constant>
// CHECK:STDOUT:   %.loc6_16.5 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc6_16.6 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- initialize_dependent_target_from_literal.carbon = $initialize_dependent_target_from_literal
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.4b7: <witness> = require_complete_type %T.d9f [template]
// CHECK:STDOUT:   %pattern_type.e6836e.1: type = pattern_type %T.d9f [template]
// CHECK:STDOUT:   %w.patt.36d: %pattern_type.e6836e.1 = ref_binding_pattern w [template]
// CHECK:STDOUT:   %w.var_patt.ed6: %pattern_type.e6836e.1 = var_pattern %w.patt.36d [template]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %.ef0: %T.d9f = splice_inst @F.%.loc6_3.5 [template]
// CHECK:STDOUT:   %.712: %empty_tuple.type = splice_inst @F.%.loc6_3.7 [template]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %.8f7: type = type_of_inst @F.%.loc6_3.9 [template]
// CHECK:STDOUT:   %.26d: %.8f7 = splice_inst @F.%.loc6_3.9 [template]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %w.patt.26c: %pattern_type.d94 = ref_binding_pattern w [concrete]
// CHECK:STDOUT:   %w.var_patt.4a6: %pattern_type.d94 = var_pattern %w.patt.26c [concrete]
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
// CHECK:STDOUT:   %bound_method.98b: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.fba: init %i32 = splice_block %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = %int_0.753] {
// CHECK:STDOUT:       %impl.elem0.2a0: %.be9 = impl_witness_access %ImplicitAs.impl_witness.196, element0 [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:       %bound_method.1bf: <bound method> = bound_method %int_0.5c6, %impl.elem0.2a0 [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:       %specific_fn: <specific function> = specific_function %impl.elem0.2a0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete = %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:       %bound_method.f0c: <bound method> = bound_method %int_0.5c6, %specific_fn [concrete = %bound_method.98b]
// CHECK:STDOUT:       %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.f0c(%int_0.5c6) [concrete = %int_0.753]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc6_3.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6ec: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.ac2: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6ec) [concrete]
// CHECK:STDOUT:   %Destroy.facet.41e7f6.1: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.ac2, %custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.51e: init %empty_tuple.type = splice_block %SelfDestruct.call {
// CHECK:STDOUT:       %.164: ref %i32 = specific_inst @F.%w.var, @F(%i32)
// CHECK:STDOUT:       %Destroy.facet.41e7f6.2: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.ac2, %custom_witness.d60edf.2) [concrete = %Destroy.facet.41e7f6.1]
// CHECK:STDOUT:       %.3735cd.1: %Destroy.type = converted %i32, %Destroy.facet.41e7f6.2 [concrete = %Destroy.facet.41e7f6.1]
// CHECK:STDOUT:       %Destroy.facet.41e7f6.3: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.ac2, %custom_witness.d60edf.2) [concrete = %Destroy.facet.41e7f6.1]
// CHECK:STDOUT:       %.3735cd.2: %Destroy.type = converted %i32, %Destroy.facet.41e7f6.3 [concrete = %Destroy.facet.41e7f6.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.8a7c94.2(%.164)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %T.patt.loc5_16.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc5_16.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc5_18.1: type = splice_block %.loc5_18.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc5_18.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc5_16.2: type = symbolic_binding T, 0, template [template = %T.loc5_16.1 (constants.%T.d9f)]
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%T.loc5_16.2: type) {
// CHECK:STDOUT:   %T.patt.loc5_16.2: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc5_16.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc5_16.1: type = symbolic_binding T, 0, template [template = %T.loc5_16.1 (constants.%T.d9f)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %T.loc5_16.1 [template = %require_complete (constants.%require_complete.4b7)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc5_16.1 [template = %pattern_type (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %w.patt.loc6_15.2: @F.%pattern_type (%pattern_type.e6836e.1) = ref_binding_pattern w [template = %w.patt.loc6_15.2 (constants.%w.patt.36d)]
// CHECK:STDOUT:   %w.var_patt.loc6_3.2: @F.%pattern_type (%pattern_type.e6836e.1) = var_pattern %w.patt.loc6_15.2 [template = %w.var_patt.loc6_3.2 (constants.%w.var_patt.ed6)]
// CHECK:STDOUT:   %.loc6_3.5: <instruction> = initialize_action %int_0, %T.loc5_16.1, %w.var, none, false [template]
// CHECK:STDOUT:   %.loc6_3.6: @F.%T.loc5_16.1 (%T.d9f) = splice_inst %.loc6_3.5 [template = %.loc6_3.6 (constants.%.ef0)]
// CHECK:STDOUT:   %.loc6_3.7: <instruction> = destroy_temporaries_action (%.loc6_3.5), invalid [template]
// CHECK:STDOUT:   %.loc6_3.8: %empty_tuple.type = splice_inst %.loc6_3.7 [template = %.loc6_3.8 (constants.%.712)]
// CHECK:STDOUT:   %.loc6_3.9: <instruction> = call_action (constants.%SelfDestruct, %w.var), true [template]
// CHECK:STDOUT:   %.loc6_3.10: type = type_of_inst %.loc6_3.9 [template = %.loc6_3.10 (constants.%.8f7)]
// CHECK:STDOUT:   %.loc6_3.11: @F.%.loc6_3.10 (%.8f7) = splice_inst %.loc6_3.9 [template = %.loc6_3.11 (constants.%.26d)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %w.var: ref @F.%T.loc5_16.1 (%T.d9f) = var_storage %w.var_patt.loc6_3.1
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %.loc6_3.1: @F.%T.loc5_16.1 (%T.d9f) = splice_inst %.loc6_3.5 [template = %.loc6_3.6 (constants.%.ef0)]
// CHECK:STDOUT:     assign %w.var, %.loc6_3.1
// CHECK:STDOUT:     %T.ref: type = name_ref T, %T.loc5_16.2 [template = %T.loc5_16.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %w: ref @F.%T.loc5_16.1 (%T.d9f) = wrapper_binding w, %w.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %w.patt.loc6_15.1: @F.%pattern_type (%pattern_type.e6836e.1) = ref_binding_pattern w [template = %w.patt.loc6_15.2 (constants.%w.patt.36d)]
// CHECK:STDOUT:       %w.var_patt.loc6_3.1: @F.%pattern_type (%pattern_type.e6836e.1) = var_pattern %w.patt.loc6_15.1 [template = %w.var_patt.loc6_3.2 (constants.%w.var_patt.ed6)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc6_3.2: %empty_tuple.type = splice_inst %.loc6_3.7 [template = %.loc6_3.8 (constants.%.712)]
// CHECK:STDOUT:     %.loc6_3.3: type = type_of_inst %.loc6_3.9 [template = %.loc6_3.10 (constants.%.8f7)]
// CHECK:STDOUT:     %.loc6_3.4: @F.%.loc6_3.10 (%.8f7) = splice_inst %.loc6_3.9 [template = %.loc6_3.11 (constants.%.26d)]
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc5_16.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc5_16.1 => constants.%T.d9f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc5_16.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc5_16.1 => constants.%i32
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.f8a
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %w.patt.loc6_15.2 => constants.%w.patt.26c
// CHECK:STDOUT:   %w.var_patt.loc6_3.2 => constants.%w.var_patt.4a6
// CHECK:STDOUT:   %.loc6_3.5 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc6_3.6 => constants.%int_0.753
// CHECK:STDOUT:   %.loc6_3.7 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc6_3.8 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc6_3.9 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc6_3.10 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc6_3.11 => <not constant>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- initialize_primitive.carbon = $initialize_primitive
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66dc0.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.d9fe7a.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.e6836e.1: type = pattern_type %T.d9fe7a.1 [template]
// CHECK:STDOUT:   %x.param_patt.488: %pattern_type.e6836e.1 = value_param_pattern [template]
// CHECK:STDOUT:   %x.patt.c5e: %pattern_type.e6836e.1 = wrapper_binding_pattern x, %x.param_patt.488 [template]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.4b7: <witness> = require_complete_type %T.d9fe7a.1 [template]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %w.patt: %pattern_type.d94 = ref_binding_pattern w [concrete]
// CHECK:STDOUT:   %w.var_patt: %pattern_type.d94 = var_pattern %w.patt [concrete]
// CHECK:STDOUT:   %.b58: %i32 = splice_inst @F.%.loc6_3.3 [template]
// CHECK:STDOUT:   %.0e5: %empty_tuple.type = splice_inst @F.%.loc6_3.5 [template]
// CHECK:STDOUT:   %x.param_patt.051: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.0f7: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt.051 [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.416: init %i32 = splice_block %Int.as.Copy.impl.Op.call {
// CHECK:STDOUT:       %.8aa: %i32 = specific_inst @F.%x.ref, @F(%i32)
// CHECK:STDOUT:       %impl.elem0.d40: %.14c = impl_witness_access %Copy.impl_witness.2b9, element0 [concrete = %Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:       %bound_method.b89: <bound method> = bound_method %.8aa, %impl.elem0.d40
// CHECK:STDOUT:       %specific_fn: <specific function> = specific_function %impl.elem0.d40, @Int.as.Copy.impl.Op(%int_32) [concrete = %Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:       %bound_method.02c: <bound method> = bound_method %.8aa, %specific_fn
// CHECK:STDOUT:       %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.02c(%.8aa)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %T.patt.loc5_16.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc5_16.2 (constants.%T.patt.f66dc0.1)]
// CHECK:STDOUT:     %x.param_patt.loc5_25.1: @F.%pattern_type (%pattern_type.e6836e.1) = value_param_pattern [template = %x.param_patt.loc5_25.2 (constants.%x.param_patt.488)]
// CHECK:STDOUT:     %x.patt.loc5_25.1: @F.%pattern_type (%pattern_type.e6836e.1) = wrapper_binding_pattern x, %x.param_patt.loc5_25.1 [template = %x.patt.loc5_25.2 (constants.%x.patt.c5e)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc5_18.1: type = splice_block %.loc5_18.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc5_18.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc5_16.2: type = symbolic_binding T, 0, template [template = %T.loc5_16.1 (constants.%T.d9fe7a.1)]
// CHECK:STDOUT:     %x.param: @F.%T.loc5_16.1 (%T.d9fe7a.1) = value_param call_param0
// CHECK:STDOUT:     %T.ref: type = name_ref T, %T.loc5_16.2 [template = %T.loc5_16.1 (constants.%T.d9fe7a.1)]
// CHECK:STDOUT:     %x: @F.%T.loc5_16.1 (%T.d9fe7a.1) = wrapper_binding x, %x.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%T.loc5_16.2: type) {
// CHECK:STDOUT:   %T.patt.loc5_16.2: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc5_16.2 (constants.%T.patt.f66dc0.1)]
// CHECK:STDOUT:   %T.loc5_16.1: type = symbolic_binding T, 0, template [template = %T.loc5_16.1 (constants.%T.d9fe7a.1)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc5_16.1 [template = %pattern_type (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %x.param_patt.loc5_25.2: @F.%pattern_type (%pattern_type.e6836e.1) = value_param_pattern [template = %x.param_patt.loc5_25.2 (constants.%x.param_patt.488)]
// CHECK:STDOUT:   %x.patt.loc5_25.2: @F.%pattern_type (%pattern_type.e6836e.1) = wrapper_binding_pattern x, %x.param_patt.loc5_25.2 [template = %x.patt.loc5_25.2 (constants.%x.patt.c5e)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %T.loc5_16.1 [template = %require_complete (constants.%require_complete.4b7)]
// CHECK:STDOUT:   %.loc6_3.3: <instruction> = initialize_action %x.ref, constants.%i32, %w.var, none, false [template]
// CHECK:STDOUT:   %.loc6_3.4: %i32 = splice_inst %.loc6_3.3 [template = %.loc6_3.4 (constants.%.b58)]
// CHECK:STDOUT:   %.loc6_3.5: <instruction> = destroy_temporaries_action (%.loc6_3.3), invalid [template]
// CHECK:STDOUT:   %.loc6_3.6: %empty_tuple.type = splice_inst %.loc6_3.5 [template = %.loc6_3.6 (constants.%.0e5)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @F.%T.loc5_16.1 (%T.d9fe7a.1)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %w.var: ref %i32 = var_storage %w.var_patt
// CHECK:STDOUT:     %x.ref: @F.%T.loc5_16.1 (%T.d9fe7a.1) = name_ref x, %x
// CHECK:STDOUT:     %.loc6_3.1: %i32 = splice_inst %.loc6_3.3 [template = %.loc6_3.4 (constants.%.b58)]
// CHECK:STDOUT:     assign %w.var, %.loc6_3.1
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %w: ref %i32 = wrapper_binding w, %w.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %w.patt: %pattern_type.d94 = ref_binding_pattern w [concrete = constants.%w.patt]
// CHECK:STDOUT:       %w.var_patt: %pattern_type.d94 = var_pattern %w.patt [concrete = constants.%w.var_patt]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc6_3.2: %empty_tuple.type = splice_inst %.loc6_3.5 [template = %.loc6_3.6 (constants.%.0e5)]
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_3.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc6_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T.d9fe7a.1) {
// CHECK:STDOUT:   %T.patt.loc5_16.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc5_16.1 => constants.%T.d9fe7a.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e6836e.1
// CHECK:STDOUT:   %x.param_patt.loc5_25.2 => constants.%x.param_patt.488
// CHECK:STDOUT:   %x.patt.loc5_25.2 => constants.%x.patt.c5e
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc5_16.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc5_16.1 => constants.%i32
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %x.param_patt.loc5_25.2 => constants.%x.param_patt.051
// CHECK:STDOUT:   %x.patt.loc5_25.2 => constants.%x.patt.0f7
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.f8a
// CHECK:STDOUT:   %.loc6_3.3 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc6_3.4 => <not constant>
// CHECK:STDOUT:   %.loc6_3.5 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc6_3.6 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- initialize_from_tuple.carbon = $initialize_from_tuple
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %X: type = class_type @X [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66dc0.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.d9fe7a.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.4b7: <witness> = require_complete_type %T.d9fe7a.1 [template]
// CHECK:STDOUT:   %pattern_type.e6836e.1: type = pattern_type %T.d9fe7a.1 [template]
// CHECK:STDOUT:   %w.patt.36d: %pattern_type.e6836e.1 = ref_binding_pattern w [template]
// CHECK:STDOUT:   %w.var_patt.ed6: %pattern_type.e6836e.1 = var_pattern %w.patt.36d [template]
// CHECK:STDOUT:   %tuple.type.92e: type = tuple_type (%X, %X, %X) [concrete]
// CHECK:STDOUT:   %.ef0: %T.d9fe7a.1 = splice_inst @F.%.loc9_3.5 [template]
// CHECK:STDOUT:   %.712: %empty_tuple.type = splice_inst @F.%.loc9_3.7 [template]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %.8f7: type = type_of_inst @F.%.loc9_3.9 [template]
// CHECK:STDOUT:   %.26d: %.8f7 = splice_inst @F.%.loc9_3.9 [template]
// CHECK:STDOUT:   %Y: type = class_type @Y [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c3b: type = facet_type <@ImplicitAs, @ImplicitAs(%Y)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.cb6: <witness> = impl_witness @tuple.type.as.ImplicitAs.impl.%ImplicitAs.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.eca: type = pattern_type %tuple.type.92e [concrete]
// CHECK:STDOUT:   %pattern_type.7ab: type = pattern_type %Y [concrete]
// CHECK:STDOUT:   %tuple.type.as.ImplicitAs.impl.Convert.type: type = fn_type @tuple.type.as.ImplicitAs.impl.Convert [concrete]
// CHECK:STDOUT:   %tuple.type.as.ImplicitAs.impl.Convert: %tuple.type.as.ImplicitAs.impl.Convert.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c3b = facet_value %tuple.type.92e, (%ImplicitAs.impl_witness.cb6) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.505: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Y, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %N.5b4: Core.IntLiteral = symbolic_binding N, 1 [symbolic]
// CHECK:STDOUT:   %Array.2ee: type = class_type @Array, @Array(%X, %int_3) [concrete]
// CHECK:STDOUT:   %complete_type.8ad: <witness> = complete_type_witness %tuple.type.92e [concrete]
// CHECK:STDOUT:   %w.patt.689: %pattern_type.eca = ref_binding_pattern w [concrete]
// CHECK:STDOUT:   %w.var_patt.e50: %pattern_type.eca = var_pattern %w.patt.689 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ddb: ref %X = splice_block %tuple.elem0 {
// CHECK:STDOUT:       %.6c1867.2: ref %tuple.type.92e = specific_inst @F.%w.var, @F(%tuple.type.92e)
// CHECK:STDOUT:       %tuple.elem0: ref %X = tuple_access %.6c1867.2, element0
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.tuple_access.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %tuple.elem1: ref %X = tuple_access %.6c1867.2, element1
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.tuple_access.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %tuple.elem2: ref %X = tuple_access %.6c1867.2, element2
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.tuple_init: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.55e: init %tuple.type.92e to %.6c1867.2 = tuple_init (@F.%Make.call.loc9_27, @F.%Make.call.loc9_35, @F.%Make.call.loc9_43)
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %TrivialDestroy.type: type = facet_type <@TrivialDestroy> [concrete]
// CHECK:STDOUT:   %T.3eb: %TrivialDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_3.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.8d3: %SubobjectDestroy.type = facet_value %X, (%custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.fb5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.8d3) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_3.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.254: %SubobjectDestroy.type = facet_value %tuple.type.92e, (%custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.9d9: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.254) [concrete]
// CHECK:STDOUT:   %Destroy.facet.bccd32.1: %Destroy.type = facet_value %tuple.type.92e, (%DestroyImpl.impl_witness.9d9, %custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.5ec: init %empty_tuple.type = splice_block %SelfDestruct.call.95a {
// CHECK:STDOUT:       %.6c1867.1: ref %tuple.type.92e = specific_inst @F.%w.var, @F(%tuple.type.92e)
// CHECK:STDOUT:       %Destroy.facet.bccd32.2: %Destroy.type = facet_value %tuple.type.92e, (%DestroyImpl.impl_witness.9d9, %custom_witness.d60edf.3) [concrete = %Destroy.facet.bccd32.1]
// CHECK:STDOUT:       %.a141af.1: %Destroy.type = converted %tuple.type.92e, %Destroy.facet.bccd32.2 [concrete = %Destroy.facet.bccd32.1]
// CHECK:STDOUT:       %Destroy.facet.bccd32.3: %Destroy.type = facet_value %tuple.type.92e, (%DestroyImpl.impl_witness.9d9, %custom_witness.d60edf.3) [concrete = %Destroy.facet.bccd32.1]
// CHECK:STDOUT:       %.a141af.2: %Destroy.type = converted %tuple.type.92e, %Destroy.facet.bccd32.3 [concrete = %Destroy.facet.bccd32.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.95a: init %empty_tuple.type = call %SelfDestruct.specific_fn.0c6dd8.2(%.6c1867.1)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %array_type.4c0: type = array_type %int_3, %X [concrete]
// CHECK:STDOUT:   %complete_type.3e8: <witness> = complete_type_witness %array_type.4c0 [concrete]
// CHECK:STDOUT:   %pattern_type.573: type = pattern_type %Array.2ee [concrete]
// CHECK:STDOUT:   %w.patt.16b: %pattern_type.573 = ref_binding_pattern w [concrete]
// CHECK:STDOUT:   %w.var_patt.9ac: %pattern_type.573 = var_pattern %w.patt.16b [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.244: ref %X = splice_block %.850 {
// CHECK:STDOUT:       %.7ab614.2: ref %Array.2ee = specific_inst @F.%w.var, @F(%Array.2ee)
// CHECK:STDOUT:       %.850: ref %X = splice_block %.94e {
// CHECK:STDOUT:         %int_0.5c61a1.2: Core.IntLiteral = int_value 0 [concrete = %int_0.5c61a1.1]
// CHECK:STDOUT:         %.94e: ref %X = array_index %.7ab614.2, %int_0.5c61a1.2
// CHECK:STDOUT:       }
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.904: ref %X = splice_block %.e6f {
// CHECK:STDOUT:       %int_1.5b8115.2: Core.IntLiteral = int_value 1 [concrete = %int_1.5b8115.1]
// CHECK:STDOUT:       %.e6f: ref %X = array_index %.7ab614.2, %int_1.5b8115.2
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.dac: ref %X = splice_block %.413 {
// CHECK:STDOUT:       %int_2.ecc8af.2: Core.IntLiteral = int_value 2 [concrete = %int_2.ecc8af.1]
// CHECK:STDOUT:       %.413: ref %X = array_index %.7ab614.2, %int_2.ecc8af.2
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.5c61a1.1: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %int_1.5b8115.1: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %int_2.ecc8af.1: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %inst.array_init: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.22c: init %Array.2ee to %.7ab614.2 = array_init (@F.%Make.call.loc9_27, @F.%Make.call.loc9_35, @F.%Make.call.loc9_43)
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.type.a70: type = fn_type @Array.as.DestroyImpl.impl.Op.1, @Array.as.DestroyImpl.impl.506(%T.3eb, %N.5b4) [symbolic]
// CHECK:STDOUT:   %Array.as.DestroyImpl.impl.Op.efa: %Array.as.DestroyImpl.impl.Op.type.a70 = struct_value () [symbolic]
// CHECK:STDOUT:   %custom_witness.447: <witness> = custom_witness (), @TrivialDestroyImpl [concrete]
// CHECK:STDOUT:   %TrivialDestroy.facet: %TrivialDestroy.type = facet_value %X, (%custom_witness.447, %DestroyImpl.impl_witness.fb5, %custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6b7: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.048, @Array.as.DestroyImpl.impl.506(%TrivialDestroy.facet, %int_3) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_3.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.893fd8.1: %Destroy.type = facet_value %Array.2ee, (%DestroyImpl.impl_witness.6b7, %custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.b8e: init %empty_tuple.type = splice_block %SelfDestruct.call.946 {
// CHECK:STDOUT:       %.7ab614.1: ref %Array.2ee = specific_inst @F.%w.var, @F(%Array.2ee)
// CHECK:STDOUT:       %Destroy.facet.893fd8.2: %Destroy.type = facet_value %Array.2ee, (%DestroyImpl.impl_witness.6b7, %custom_witness.d60edf.4) [concrete = %Destroy.facet.893fd8.1]
// CHECK:STDOUT:       %.ffcca1.1: %Destroy.type = converted %Array.2ee, %Destroy.facet.893fd8.2 [concrete = %Destroy.facet.893fd8.1]
// CHECK:STDOUT:       %Destroy.facet.893fd8.3: %Destroy.type = facet_value %Array.2ee, (%DestroyImpl.impl_witness.6b7, %custom_witness.d60edf.4) [concrete = %Destroy.facet.893fd8.1]
// CHECK:STDOUT:       %.ffcca1.2: %Destroy.type = converted %Array.2ee, %Destroy.facet.893fd8.3 [concrete = %Destroy.facet.893fd8.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.946: init %empty_tuple.type = call %SelfDestruct.specific_fn.c31680.2(%.7ab614.1)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %w.patt.22a: %pattern_type.7ab = ref_binding_pattern w [concrete]
// CHECK:STDOUT:   %w.var_patt.565: %pattern_type.7ab = var_pattern %w.patt.22a [concrete]
// CHECK:STDOUT:   %inst.temporary_storage.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.7a56fd.1: ref %X = temporary_storage
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.temporary_storage.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.7a56fd.2: ref %X = temporary_storage
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.temporary_storage.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.7a56fd.3: ref %X = temporary_storage
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.868: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.505, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.9: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.203: init %Y = splice_block %tuple.type.as.ImplicitAs.impl.Convert.call {
// CHECK:STDOUT:       %impl.elem0.30d: %.868 = impl_witness_access %ImplicitAs.impl_witness.cb6, element0 [concrete = %tuple.type.as.ImplicitAs.impl.Convert]
// CHECK:STDOUT:       %bound_method.df5: <bound method> = bound_method @F.%.loc9_44, %impl.elem0.30d
// CHECK:STDOUT:       %.9818cb.2: ref %Y = specific_inst @F.%w.var, @F(%Y)
// CHECK:STDOUT:       %.115a55.1: ref %X = temporary @F.%.loc9_27.1, @F.%Make.call.loc9_27
// CHECK:STDOUT:       %.24a005.1: %X = acquire_value %.115a55.1
// CHECK:STDOUT:       %.115a55.2: ref %X = temporary @F.%.loc9_35.1, @F.%Make.call.loc9_35
// CHECK:STDOUT:       %.24a005.2: %X = acquire_value %.115a55.2
// CHECK:STDOUT:       %.115a55.3: ref %X = temporary @F.%.loc9_43.1, @F.%Make.call.loc9_43
// CHECK:STDOUT:       %.24a005.3: %X = acquire_value %.115a55.3
// CHECK:STDOUT:       %tuple.6e8: %tuple.type.92e = tuple_value (%.24a005.1, %.24a005.2, %.24a005.3)
// CHECK:STDOUT:       %.efc: %tuple.type.92e = converted @F.%.loc9_44, %tuple.6e8
// CHECK:STDOUT:       %tuple.type.as.ImplicitAs.impl.Convert.call: init %Y to %.9818cb.2 = call %bound_method.df5(%.efc)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.10: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.3: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.5: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_3.5 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.5: %SubobjectDestroy.WithSelf.Op.type.2cb159.5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.5: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.5), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.96d: %SubobjectDestroy.type = facet_value %Y, (%custom_witness.d60edf.5) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.406: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.96d) [concrete]
// CHECK:STDOUT:   %Destroy.facet.a4e5d6.1: %Destroy.type = facet_value %Y, (%DestroyImpl.impl_witness.406, %custom_witness.d60edf.5) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.11: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.55d: init %empty_tuple.type = splice_block %SelfDestruct.call.b04 {
// CHECK:STDOUT:       %.9818cb.1: ref %Y = specific_inst @F.%w.var, @F(%Y)
// CHECK:STDOUT:       %Destroy.facet.a4e5d6.2: %Destroy.type = facet_value %Y, (%DestroyImpl.impl_witness.406, %custom_witness.d60edf.5) [concrete = %Destroy.facet.a4e5d6.1]
// CHECK:STDOUT:       %.cd1c10.1: %Destroy.type = converted %Y, %Destroy.facet.a4e5d6.2 [concrete = %Destroy.facet.a4e5d6.1]
// CHECK:STDOUT:       %Destroy.facet.a4e5d6.3: %Destroy.type = facet_value %Y, (%DestroyImpl.impl_witness.406, %custom_witness.d60edf.5) [concrete = %Destroy.facet.a4e5d6.1]
// CHECK:STDOUT:       %.cd1c10.2: %Destroy.type = converted %Y, %Destroy.facet.a4e5d6.3 [concrete = %Destroy.facet.a4e5d6.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.b04: init %empty_tuple.type = call %SelfDestruct.specific_fn.62b970.2(%.9818cb.1)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.0fb: @Array.as.DestroyImpl.impl.506.%Array.as.DestroyImpl.impl.Op.type (%Array.as.DestroyImpl.impl.Op.type.a70) = import_ref Core//prelude/parts/array, loc{{\d+_\d+}}, loaded [symbolic = @Array.as.DestroyImpl.impl.506.%Array.as.DestroyImpl.impl.Op (constants.%Array.as.DestroyImpl.impl.Op.efa)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.048 = impl_witness_table (%Core.import_ref.0fb), @Array.as.DestroyImpl.impl.506 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %T.patt.loc8_16.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc8_16.2 (constants.%T.patt.f66dc0.1)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc8_18.1: type = splice_block %.loc8_18.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc8_18.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc8_16.2: type = symbolic_binding T, 0, template [template = %T.loc8_16.1 (constants.%T.d9fe7a.1)]
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%T.loc8_16.2: type) {
// CHECK:STDOUT:   %T.patt.loc8_16.2: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc8_16.2 (constants.%T.patt.f66dc0.1)]
// CHECK:STDOUT:   %T.loc8_16.1: type = symbolic_binding T, 0, template [template = %T.loc8_16.1 (constants.%T.d9fe7a.1)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %T.loc8_16.1 [template = %require_complete (constants.%require_complete.4b7)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc8_16.1 [template = %pattern_type (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %w.patt.loc9_15.2: @F.%pattern_type (%pattern_type.e6836e.1) = ref_binding_pattern w [template = %w.patt.loc9_15.2 (constants.%w.patt.36d)]
// CHECK:STDOUT:   %w.var_patt.loc9_3.2: @F.%pattern_type (%pattern_type.e6836e.1) = var_pattern %w.patt.loc9_15.2 [template = %w.var_patt.loc9_3.2 (constants.%w.var_patt.ed6)]
// CHECK:STDOUT:   %.loc9_27.2: <instruction> = temporary_storage_action constants.%X [template]
// CHECK:STDOUT:   %.loc9_35.2: <instruction> = temporary_storage_action constants.%X [template]
// CHECK:STDOUT:   %.loc9_43.2: <instruction> = temporary_storage_action constants.%X [template]
// CHECK:STDOUT:   %.loc9_3.5: <instruction> = initialize_action %.loc9_44, %T.loc8_16.1, %w.var, none, false [template]
// CHECK:STDOUT:   %.loc9_3.6: @F.%T.loc8_16.1 (%T.d9fe7a.1) = splice_inst %.loc9_3.5 [template = %.loc9_3.6 (constants.%.ef0)]
// CHECK:STDOUT:   %.loc9_3.7: <instruction> = destroy_temporaries_action (%.loc9_3.5), invalid [template]
// CHECK:STDOUT:   %.loc9_3.8: %empty_tuple.type = splice_inst %.loc9_3.7 [template = %.loc9_3.8 (constants.%.712)]
// CHECK:STDOUT:   %.loc9_3.9: <instruction> = call_action (constants.%SelfDestruct, %w.var), true [template]
// CHECK:STDOUT:   %.loc9_3.10: type = type_of_inst %.loc9_3.9 [template = %.loc9_3.10 (constants.%.8f7)]
// CHECK:STDOUT:   %.loc9_3.11: @F.%.loc9_3.10 (%.8f7) = splice_inst %.loc9_3.9 [template = %.loc9_3.11 (constants.%.26d)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %w.var: ref @F.%T.loc8_16.1 (%T.d9fe7a.1) = var_storage %w.var_patt.loc9_3.1
// CHECK:STDOUT:     %Make.ref.loc9_22: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:     %.loc9_27.1: ref %X = splice_inst %.loc9_27.2
// CHECK:STDOUT:     %Make.call.loc9_27: init %X to %.loc9_27.1 = call %Make.ref.loc9_22()
// CHECK:STDOUT:     %Make.ref.loc9_30: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:     %.loc9_35.1: ref %X = splice_inst %.loc9_35.2
// CHECK:STDOUT:     %Make.call.loc9_35: init %X to %.loc9_35.1 = call %Make.ref.loc9_30()
// CHECK:STDOUT:     %Make.ref.loc9_38: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:     %.loc9_43.1: ref %X = splice_inst %.loc9_43.2
// CHECK:STDOUT:     %Make.call.loc9_43: init %X to %.loc9_43.1 = call %Make.ref.loc9_38()
// CHECK:STDOUT:     %.loc9_44: %tuple.type.92e = tuple_literal (%Make.call.loc9_27, %Make.call.loc9_35, %Make.call.loc9_43)
// CHECK:STDOUT:     %.loc9_3.1: @F.%T.loc8_16.1 (%T.d9fe7a.1) = splice_inst %.loc9_3.5 [template = %.loc9_3.6 (constants.%.ef0)]
// CHECK:STDOUT:     assign %w.var, %.loc9_3.1
// CHECK:STDOUT:     %T.ref: type = name_ref T, %T.loc8_16.2 [template = %T.loc8_16.1 (constants.%T.d9fe7a.1)]
// CHECK:STDOUT:     %w: ref @F.%T.loc8_16.1 (%T.d9fe7a.1) = wrapper_binding w, %w.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %w.patt.loc9_15.1: @F.%pattern_type (%pattern_type.e6836e.1) = ref_binding_pattern w [template = %w.patt.loc9_15.2 (constants.%w.patt.36d)]
// CHECK:STDOUT:       %w.var_patt.loc9_3.1: @F.%pattern_type (%pattern_type.e6836e.1) = var_pattern %w.patt.loc9_15.1 [template = %w.var_patt.loc9_3.2 (constants.%w.var_patt.ed6)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc9_3.2: %empty_tuple.type = splice_inst %.loc9_3.7 [template = %.loc9_3.8 (constants.%.712)]
// CHECK:STDOUT:     %.loc9_3.3: type = type_of_inst %.loc9_3.9 [template = %.loc9_3.10 (constants.%.8f7)]
// CHECK:STDOUT:     %.loc9_3.4: @F.%.loc9_3.10 (%.8f7) = splice_inst %.loc9_3.9 [template = %.loc9_3.11 (constants.%.26d)]
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_3.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_3.2(%self.param: ref %X) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_3.3(%self.param: ref %tuple.type.92e) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_3.4(%self.param: ref %Array.2ee) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_3.5(%self.param: ref %Y) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T.d9fe7a.1) {
// CHECK:STDOUT:   %T.patt.loc8_16.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc8_16.1 => constants.%T.d9fe7a.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%tuple.type.92e) {
// CHECK:STDOUT:   %T.patt.loc8_16.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc8_16.1 => constants.%tuple.type.92e
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.8ad
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.eca
// CHECK:STDOUT:   %w.patt.loc9_15.2 => constants.%w.patt.689
// CHECK:STDOUT:   %w.var_patt.loc9_3.2 => constants.%w.var_patt.e50
// CHECK:STDOUT:   %.loc9_27.2 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc9_35.2 => constants.%inst.tuple_access.426619.1
// CHECK:STDOUT:   %.loc9_43.2 => constants.%inst.tuple_access.426619.2
// CHECK:STDOUT:   %.loc9_3.5 => constants.%inst.tuple_init
// CHECK:STDOUT:   %.loc9_3.6 => <not constant>
// CHECK:STDOUT:   %.loc9_3.7 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc9_3.8 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc9_3.9 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc9_3.10 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc9_3.11 => <not constant>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%Array.2ee) {
// CHECK:STDOUT:   %T.patt.loc8_16.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc8_16.1 => constants.%Array.2ee
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.3e8
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.573
// CHECK:STDOUT:   %w.patt.loc9_15.2 => constants.%w.patt.16b
// CHECK:STDOUT:   %w.var_patt.loc9_3.2 => constants.%w.var_patt.9ac
// CHECK:STDOUT:   %.loc9_27.2 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc9_35.2 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc9_43.2 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc9_3.5 => constants.%inst.array_init
// CHECK:STDOUT:   %.loc9_3.6 => <not constant>
// CHECK:STDOUT:   %.loc9_3.7 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc9_3.8 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc9_3.9 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc9_3.10 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc9_3.11 => <not constant>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%Y) {
// CHECK:STDOUT:   %T.patt.loc8_16.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc8_16.1 => constants.%Y
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.357
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.7ab
// CHECK:STDOUT:   %w.patt.loc9_15.2 => constants.%w.patt.22a
// CHECK:STDOUT:   %w.var_patt.loc9_3.2 => constants.%w.var_patt.565
// CHECK:STDOUT:   %.loc9_27.2 => constants.%inst.temporary_storage.426619.1
// CHECK:STDOUT:   %.loc9_35.2 => constants.%inst.temporary_storage.426619.2
// CHECK:STDOUT:   %.loc9_43.2 => constants.%inst.temporary_storage.426619.3
// CHECK:STDOUT:   %.loc9_3.5 => constants.%inst.splice_block.426619.9
// CHECK:STDOUT:   %.loc9_3.6 => <not constant>
// CHECK:STDOUT:   %.loc9_3.7 => constants.%inst.splice_block.426619.10
// CHECK:STDOUT:   %.loc9_3.8 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc9_3.9 => constants.%inst.splice_block.426619.11
// CHECK:STDOUT:   %.loc9_3.10 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc9_3.11 => <not constant>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- initialize_from_nested_literal.carbon = $initialize_from_nested_literal
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %X: type = class_type @X [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.4b7: <witness> = require_complete_type %T.d9f [template]
// CHECK:STDOUT:   %pattern_type.e6836e.1: type = pattern_type %T.d9f [template]
// CHECK:STDOUT:   %w.patt.36d: %pattern_type.e6836e.1 = ref_binding_pattern w [template]
// CHECK:STDOUT:   %w.var_patt.ed6: %pattern_type.e6836e.1 = var_pattern %w.patt.36d [template]
// CHECK:STDOUT:   %struct_type.a.b.f38: type = struct_type {.a: %X, .b: %X} [concrete]
// CHECK:STDOUT:   %tuple.type.4c2: type = tuple_type (%struct_type.a.b.f38, %X) [concrete]
// CHECK:STDOUT:   %.ef0: %T.d9f = splice_inst @F.%.loc9_3.5 [template]
// CHECK:STDOUT:   %.712: %empty_tuple.type = splice_inst @F.%.loc9_3.7 [template]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %.8f7: type = type_of_inst @F.%.loc9_3.9 [template]
// CHECK:STDOUT:   %.26d: %.8f7 = splice_inst @F.%.loc9_3.9 [template]
// CHECK:STDOUT:   %Y: type = class_type @Y [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c3b: type = facet_type <@ImplicitAs, @ImplicitAs(%Y)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness: <witness> = impl_witness @X.as.ImplicitAs.impl.%ImplicitAs.impl_witness_table [concrete]
// CHECK:STDOUT:   %X.as.ImplicitAs.impl.Convert.type: type = fn_type @X.as.ImplicitAs.impl.Convert [concrete]
// CHECK:STDOUT:   %X.as.ImplicitAs.impl.Convert: %X.as.ImplicitAs.impl.Convert.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c3b = facet_value %X, (%ImplicitAs.impl_witness) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.994: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%Y, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Z: type = class_type @Z [concrete]
// CHECK:STDOUT:   %struct_type.a.b.297: type = struct_type {.a: %X, .b: %Y} [concrete]
// CHECK:STDOUT:   %struct_type.a.b.095: type = struct_type {.a: %Y, .b: %Y} [concrete]
// CHECK:STDOUT:   %tuple.type.2f4: type = tuple_type (%struct_type.a.b.095, %Y) [concrete]
// CHECK:STDOUT:   %tuple.type.bb4: type = tuple_type (%Z, %Y) [concrete]
// CHECK:STDOUT:   %complete_type.9dc: <witness> = complete_type_witness %tuple.type.4c2 [concrete]
// CHECK:STDOUT:   %pattern_type.9a0: type = pattern_type %tuple.type.4c2 [concrete]
// CHECK:STDOUT:   %w.patt.a80: %pattern_type.9a0 = ref_binding_pattern w [concrete]
// CHECK:STDOUT:   %w.var_patt.607: %pattern_type.9a0 = var_pattern %w.patt.a80 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f74: ref %X = splice_block %.c1c {
// CHECK:STDOUT:       %.643367.2: ref %tuple.type.4c2 = specific_inst @F.%w.var, @F(%tuple.type.4c2)
// CHECK:STDOUT:       %.c1c: ref %X = splice_block %.da1 {
// CHECK:STDOUT:         %tuple.elem0.54e: ref %struct_type.a.b.f38 = tuple_access %.643367.2, element0
// CHECK:STDOUT:         %.da1: ref %X = struct_access %tuple.elem0.54e, element0
// CHECK:STDOUT:       }
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.struct_access: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.7f7: ref %X = struct_access %tuple.elem0.54e, element1
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.tuple_access: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %tuple.elem1.04e: ref %X = tuple_access %.643367.2, element1
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.bc4: init %tuple.type.4c2 = splice_block %.e9c {
// CHECK:STDOUT:       %.89b: init %struct_type.a.b.f38 to %tuple.elem0.54e = struct_init (@F.%Make.call.loc9_33, @F.%Make.call.loc9_46)
// CHECK:STDOUT:       %.fe2: init %struct_type.a.b.f38 = converted @F.%.loc9_47, %.89b
// CHECK:STDOUT:       %.e9c: init %tuple.type.4c2 to %.643367.2 = tuple_init (%.fe2, @F.%Make.call.loc9_55)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_3.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.78a: %SubobjectDestroy.type = facet_value %tuple.type.4c2, (%custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.574: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.78a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.86ee79.1: %Destroy.type = facet_value %tuple.type.4c2, (%DestroyImpl.impl_witness.574, %custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.0db: init %empty_tuple.type = splice_block %SelfDestruct.call.1b0 {
// CHECK:STDOUT:       %.643367.1: ref %tuple.type.4c2 = specific_inst @F.%w.var, @F(%tuple.type.4c2)
// CHECK:STDOUT:       %Destroy.facet.86ee79.2: %Destroy.type = facet_value %tuple.type.4c2, (%DestroyImpl.impl_witness.574, %custom_witness.d60edf.4) [concrete = %Destroy.facet.86ee79.1]
// CHECK:STDOUT:       %.484a1f.1: %Destroy.type = converted %tuple.type.4c2, %Destroy.facet.86ee79.2 [concrete = %Destroy.facet.86ee79.1]
// CHECK:STDOUT:       %Destroy.facet.86ee79.3: %Destroy.type = facet_value %tuple.type.4c2, (%DestroyImpl.impl_witness.574, %custom_witness.d60edf.4) [concrete = %Destroy.facet.86ee79.1]
// CHECK:STDOUT:       %.484a1f.2: %Destroy.type = converted %tuple.type.4c2, %Destroy.facet.86ee79.3 [concrete = %Destroy.facet.86ee79.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.1b0: init %empty_tuple.type = call %SelfDestruct.specific_fn.99fa71.2(%.643367.1)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type.8ea: <witness> = complete_type_witness %tuple.type.2f4 [concrete]
// CHECK:STDOUT:   %pattern_type.2cd: type = pattern_type %tuple.type.2f4 [concrete]
// CHECK:STDOUT:   %w.patt.e8c: %pattern_type.2cd = ref_binding_pattern w [concrete]
// CHECK:STDOUT:   %w.var_patt.61a: %pattern_type.2cd = var_pattern %w.patt.e8c [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.e00: ref %X = splice_block %.eb8 {
// CHECK:STDOUT:       %.2b9351.2: ref %tuple.type.2f4 = specific_inst @F.%w.var, @F(%tuple.type.2f4)
// CHECK:STDOUT:       %.eb8: ref %X = splice_block %.7a56fd.5 {
// CHECK:STDOUT:         %tuple.elem0.247: ref %struct_type.a.b.095 = tuple_access %.2b9351.2, element0
// CHECK:STDOUT:         %.7a56fd.5: ref %X = temporary_storage
// CHECK:STDOUT:       }
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.temporary_storage.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.7a56fd.1: ref %X = temporary_storage
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.temporary_storage.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.7a56fd.2: ref %X = temporary_storage
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.02f: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.994, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.588: init %tuple.type.2f4 = splice_block %.759 {
// CHECK:STDOUT:       %impl.elem0.66c9c0.3: %.02f = impl_witness_access %ImplicitAs.impl_witness, element0 [concrete = %X.as.ImplicitAs.impl.Convert]
// CHECK:STDOUT:       %bound_method.085aa3.3: <bound method> = bound_method @F.%Make.call.loc9_33, %impl.elem0.66c9c0.3
// CHECK:STDOUT:       %.22f: ref %Y = struct_access %tuple.elem0.247, element0
// CHECK:STDOUT:       %.115a55.3: ref %X = temporary @F.%.loc9_33.1, @F.%Make.call.loc9_33
// CHECK:STDOUT:       %.24a005.3: %X = acquire_value %.115a55.3
// CHECK:STDOUT:       %X.as.ImplicitAs.impl.Convert.call.902: init %Y to %.22f = call %bound_method.085aa3.3(%.24a005.3)
// CHECK:STDOUT:       %.80c: init %Y = converted @F.%Make.call.loc9_33, %X.as.ImplicitAs.impl.Convert.call.902
// CHECK:STDOUT:       %impl.elem0.66c9c0.4: %.02f = impl_witness_access %ImplicitAs.impl_witness, element0 [concrete = %X.as.ImplicitAs.impl.Convert]
// CHECK:STDOUT:       %bound_method.085aa3.4: <bound method> = bound_method @F.%Make.call.loc9_46, %impl.elem0.66c9c0.4
// CHECK:STDOUT:       %.067: ref %Y = struct_access %tuple.elem0.247, element1
// CHECK:STDOUT:       %.115a55.4: ref %X = temporary @F.%.loc9_46.1, @F.%Make.call.loc9_46
// CHECK:STDOUT:       %.24a005.4: %X = acquire_value %.115a55.4
// CHECK:STDOUT:       %X.as.ImplicitAs.impl.Convert.call.36c: init %Y to %.067 = call %bound_method.085aa3.4(%.24a005.4)
// CHECK:STDOUT:       %.bf6: init %Y = converted @F.%Make.call.loc9_46, %X.as.ImplicitAs.impl.Convert.call.36c
// CHECK:STDOUT:       %.4773: init %struct_type.a.b.095 to %tuple.elem0.247 = struct_init (%.80c, %.bf6)
// CHECK:STDOUT:       %.0e3: init %struct_type.a.b.095 = converted @F.%.loc9_47, %.4773
// CHECK:STDOUT:       %impl.elem0.66c9c0.5: %.02f = impl_witness_access %ImplicitAs.impl_witness, element0 [concrete = %X.as.ImplicitAs.impl.Convert]
// CHECK:STDOUT:       %bound_method.085aa3.5: <bound method> = bound_method @F.%Make.call.loc9_55, %impl.elem0.66c9c0.5
// CHECK:STDOUT:       %tuple.elem1.584: ref %Y = tuple_access %.2b9351.2, element1
// CHECK:STDOUT:       %.115a55.5: ref %X = temporary @F.%.loc9_55.1, @F.%Make.call.loc9_55
// CHECK:STDOUT:       %.24a005.5: %X = acquire_value %.115a55.5
// CHECK:STDOUT:       %X.as.ImplicitAs.impl.Convert.call.5f4: init %Y to %tuple.elem1.584 = call %bound_method.085aa3.5(%.24a005.5)
// CHECK:STDOUT:       %.b54: init %Y = converted @F.%Make.call.loc9_55, %X.as.ImplicitAs.impl.Convert.call.5f4
// CHECK:STDOUT:       %.759: init %tuple.type.2f4 to %.2b9351.2 = tuple_init (%.0e3, %.b54)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_3.7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.c35: %SubobjectDestroy.type = facet_value %tuple.type.2f4, (%custom_witness.d60edf.7) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.ff0: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.c35) [concrete]
// CHECK:STDOUT:   %Destroy.facet.6f40dd.1: %Destroy.type = facet_value %tuple.type.2f4, (%DestroyImpl.impl_witness.ff0, %custom_witness.d60edf.7) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.b4d: init %empty_tuple.type = splice_block %SelfDestruct.call.c83 {
// CHECK:STDOUT:       %.2b9351.1: ref %tuple.type.2f4 = specific_inst @F.%w.var, @F(%tuple.type.2f4)
// CHECK:STDOUT:       %Destroy.facet.6f40dd.2: %Destroy.type = facet_value %tuple.type.2f4, (%DestroyImpl.impl_witness.ff0, %custom_witness.d60edf.7) [concrete = %Destroy.facet.6f40dd.1]
// CHECK:STDOUT:       %.5d1599.1: %Destroy.type = converted %tuple.type.2f4, %Destroy.facet.6f40dd.2 [concrete = %Destroy.facet.6f40dd.1]
// CHECK:STDOUT:       %Destroy.facet.6f40dd.3: %Destroy.type = facet_value %tuple.type.2f4, (%DestroyImpl.impl_witness.ff0, %custom_witness.d60edf.7) [concrete = %Destroy.facet.6f40dd.1]
// CHECK:STDOUT:       %.5d1599.2: %Destroy.type = converted %tuple.type.2f4, %Destroy.facet.6f40dd.3 [concrete = %Destroy.facet.6f40dd.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.c83: init %empty_tuple.type = call %SelfDestruct.specific_fn.5c0b02.2(%.2b9351.1)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type.561: <witness> = complete_type_witness %tuple.type.bb4 [concrete]
// CHECK:STDOUT:   %pattern_type.8b0: type = pattern_type %tuple.type.bb4 [concrete]
// CHECK:STDOUT:   %w.patt.d74: %pattern_type.8b0 = ref_binding_pattern w [concrete]
// CHECK:STDOUT:   %w.var_patt.e1e: %pattern_type.8b0 = var_pattern %w.patt.d74 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.9: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.5a8: ref %X = splice_block %.b51 {
// CHECK:STDOUT:       %.eaf8eb.2: ref %tuple.type.bb4 = specific_inst @F.%w.var, @F(%tuple.type.bb4)
// CHECK:STDOUT:       %.b51: ref %X = splice_block %.e22 {
// CHECK:STDOUT:         %tuple.elem0.7a5: ref %Z = tuple_access %.eaf8eb.2, element0
// CHECK:STDOUT:         %.e22: ref %X = class_element_access %tuple.elem0.7a5, element0
// CHECK:STDOUT:       }
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.temporary_storage.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.7a56fd.3: ref %X = temporary_storage
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.temporary_storage.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.7a56fd.4: ref %X = temporary_storage
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.10: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ff8: init %tuple.type.bb4 = splice_block %.9e8 {
// CHECK:STDOUT:       %impl.elem0.66c9c0.1: %.02f = impl_witness_access %ImplicitAs.impl_witness, element0 [concrete = %X.as.ImplicitAs.impl.Convert]
// CHECK:STDOUT:       %bound_method.085aa3.1: <bound method> = bound_method @F.%Make.call.loc9_46, %impl.elem0.66c9c0.1
// CHECK:STDOUT:       %.316: ref %Y = class_element_access %tuple.elem0.7a5, element1
// CHECK:STDOUT:       %.115a55.1: ref %X = temporary @F.%.loc9_46.1, @F.%Make.call.loc9_46
// CHECK:STDOUT:       %.24a005.1: %X = acquire_value %.115a55.1
// CHECK:STDOUT:       %X.as.ImplicitAs.impl.Convert.call.3c2: init %Y to %.316 = call %bound_method.085aa3.1(%.24a005.1)
// CHECK:STDOUT:       %.f66: init %Y = converted @F.%Make.call.loc9_46, %X.as.ImplicitAs.impl.Convert.call.3c2
// CHECK:STDOUT:       %.992: init %Z to %tuple.elem0.7a5 = class_init (@F.%Make.call.loc9_33, %.f66)
// CHECK:STDOUT:       %.2ff: init %Z = converted @F.%.loc9_47, %.992
// CHECK:STDOUT:       %impl.elem0.66c9c0.2: %.02f = impl_witness_access %ImplicitAs.impl_witness, element0 [concrete = %X.as.ImplicitAs.impl.Convert]
// CHECK:STDOUT:       %bound_method.085aa3.2: <bound method> = bound_method @F.%Make.call.loc9_55, %impl.elem0.66c9c0.2
// CHECK:STDOUT:       %tuple.elem1.e17: ref %Y = tuple_access %.eaf8eb.2, element1
// CHECK:STDOUT:       %.115a55.2: ref %X = temporary @F.%.loc9_55.1, @F.%Make.call.loc9_55
// CHECK:STDOUT:       %.24a005.2: %X = acquire_value %.115a55.2
// CHECK:STDOUT:       %X.as.ImplicitAs.impl.Convert.call.4e1: init %Y to %tuple.elem1.e17 = call %bound_method.085aa3.2(%.24a005.2)
// CHECK:STDOUT:       %.414: init %Y = converted @F.%Make.call.loc9_55, %X.as.ImplicitAs.impl.Convert.call.4e1
// CHECK:STDOUT:       %.9e8: init %tuple.type.bb4 to %.eaf8eb.2 = tuple_init (%.2ff, %.414)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.11: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.3: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.10: type = fn_type @SubobjectDestroy.WithSelf.Op.loc9_3.10 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.10: %SubobjectDestroy.WithSelf.Op.type.2cb159.10 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.10: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.10), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.601: %SubobjectDestroy.type = facet_value %tuple.type.bb4, (%custom_witness.d60edf.10) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.47b: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.601) [concrete]
// CHECK:STDOUT:   %Destroy.facet.350ef3.1: %Destroy.type = facet_value %tuple.type.bb4, (%DestroyImpl.impl_witness.47b, %custom_witness.d60edf.10) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.12: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.595: init %empty_tuple.type = splice_block %SelfDestruct.call.c1e {
// CHECK:STDOUT:       %.eaf8eb.1: ref %tuple.type.bb4 = specific_inst @F.%w.var, @F(%tuple.type.bb4)
// CHECK:STDOUT:       %Destroy.facet.350ef3.2: %Destroy.type = facet_value %tuple.type.bb4, (%DestroyImpl.impl_witness.47b, %custom_witness.d60edf.10) [concrete = %Destroy.facet.350ef3.1]
// CHECK:STDOUT:       %.38b01f.1: %Destroy.type = converted %tuple.type.bb4, %Destroy.facet.350ef3.2 [concrete = %Destroy.facet.350ef3.1]
// CHECK:STDOUT:       %Destroy.facet.350ef3.3: %Destroy.type = facet_value %tuple.type.bb4, (%DestroyImpl.impl_witness.47b, %custom_witness.d60edf.10) [concrete = %Destroy.facet.350ef3.1]
// CHECK:STDOUT:       %.38b01f.2: %Destroy.type = converted %tuple.type.bb4, %Destroy.facet.350ef3.3 [concrete = %Destroy.facet.350ef3.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call.c1e: init %empty_tuple.type = call %SelfDestruct.specific_fn.d34055.2(%.eaf8eb.1)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/parts/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %T.patt.loc8_16.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc8_16.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc8_18.1: type = splice_block %.loc8_18.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc8_18.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc8_16.2: type = symbolic_binding T, 0, template [template = %T.loc8_16.1 (constants.%T.d9f)]
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%T.loc8_16.2: type) {
// CHECK:STDOUT:   %T.patt.loc8_16.2: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc8_16.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc8_16.1: type = symbolic_binding T, 0, template [template = %T.loc8_16.1 (constants.%T.d9f)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %T.loc8_16.1 [template = %require_complete (constants.%require_complete.4b7)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc8_16.1 [template = %pattern_type (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %w.patt.loc9_15.2: @F.%pattern_type (%pattern_type.e6836e.1) = ref_binding_pattern w [template = %w.patt.loc9_15.2 (constants.%w.patt.36d)]
// CHECK:STDOUT:   %w.var_patt.loc9_3.2: @F.%pattern_type (%pattern_type.e6836e.1) = var_pattern %w.patt.loc9_15.2 [template = %w.var_patt.loc9_3.2 (constants.%w.var_patt.ed6)]
// CHECK:STDOUT:   %.loc9_33.2: <instruction> = temporary_storage_action constants.%X [template]
// CHECK:STDOUT:   %.loc9_46.2: <instruction> = temporary_storage_action constants.%X [template]
// CHECK:STDOUT:   %.loc9_55.2: <instruction> = temporary_storage_action constants.%X [template]
// CHECK:STDOUT:   %.loc9_3.5: <instruction> = initialize_action %.loc9_56, %T.loc8_16.1, %w.var, none, false [template]
// CHECK:STDOUT:   %.loc9_3.6: @F.%T.loc8_16.1 (%T.d9f) = splice_inst %.loc9_3.5 [template = %.loc9_3.6 (constants.%.ef0)]
// CHECK:STDOUT:   %.loc9_3.7: <instruction> = destroy_temporaries_action (%.loc9_3.5), invalid [template]
// CHECK:STDOUT:   %.loc9_3.8: %empty_tuple.type = splice_inst %.loc9_3.7 [template = %.loc9_3.8 (constants.%.712)]
// CHECK:STDOUT:   %.loc9_3.9: <instruction> = call_action (constants.%SelfDestruct, %w.var), true [template]
// CHECK:STDOUT:   %.loc9_3.10: type = type_of_inst %.loc9_3.9 [template = %.loc9_3.10 (constants.%.8f7)]
// CHECK:STDOUT:   %.loc9_3.11: @F.%.loc9_3.10 (%.8f7) = splice_inst %.loc9_3.9 [template = %.loc9_3.11 (constants.%.26d)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %w.var: ref @F.%T.loc8_16.1 (%T.d9f) = var_storage %w.var_patt.loc9_3.1
// CHECK:STDOUT:     %Make.ref.loc9_28: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:     %.loc9_33.1: ref %X = splice_inst %.loc9_33.2
// CHECK:STDOUT:     %Make.call.loc9_33: init %X to %.loc9_33.1 = call %Make.ref.loc9_28()
// CHECK:STDOUT:     %Make.ref.loc9_41: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:     %.loc9_46.1: ref %X = splice_inst %.loc9_46.2
// CHECK:STDOUT:     %Make.call.loc9_46: init %X to %.loc9_46.1 = call %Make.ref.loc9_41()
// CHECK:STDOUT:     %.loc9_47: %struct_type.a.b.f38 = struct_literal (%Make.call.loc9_33, %Make.call.loc9_46)
// CHECK:STDOUT:     %Make.ref.loc9_50: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:     %.loc9_55.1: ref %X = splice_inst %.loc9_55.2
// CHECK:STDOUT:     %Make.call.loc9_55: init %X to %.loc9_55.1 = call %Make.ref.loc9_50()
// CHECK:STDOUT:     %.loc9_56: %tuple.type.4c2 = tuple_literal (%.loc9_47, %Make.call.loc9_55)
// CHECK:STDOUT:     %.loc9_3.1: @F.%T.loc8_16.1 (%T.d9f) = splice_inst %.loc9_3.5 [template = %.loc9_3.6 (constants.%.ef0)]
// CHECK:STDOUT:     assign %w.var, %.loc9_3.1
// CHECK:STDOUT:     %T.ref: type = name_ref T, %T.loc8_16.2 [template = %T.loc8_16.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %w: ref @F.%T.loc8_16.1 (%T.d9f) = wrapper_binding w, %w.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %w.patt.loc9_15.1: @F.%pattern_type (%pattern_type.e6836e.1) = ref_binding_pattern w [template = %w.patt.loc9_15.2 (constants.%w.patt.36d)]
// CHECK:STDOUT:       %w.var_patt.loc9_3.1: @F.%pattern_type (%pattern_type.e6836e.1) = var_pattern %w.patt.loc9_15.1 [template = %w.var_patt.loc9_3.2 (constants.%w.var_patt.ed6)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc9_3.2: %empty_tuple.type = splice_inst %.loc9_3.7 [template = %.loc9_3.8 (constants.%.712)]
// CHECK:STDOUT:     %.loc9_3.3: type = type_of_inst %.loc9_3.9 [template = %.loc9_3.10 (constants.%.8f7)]
// CHECK:STDOUT:     %.loc9_3.4: @F.%.loc9_3.10 (%.8f7) = splice_inst %.loc9_3.9 [template = %.loc9_3.11 (constants.%.26d)]
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_3.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_3.2(%self.param: ref %X) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_3.3(%self.param: ref %struct_type.a.b.f38) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_3.4(%self.param: ref %tuple.type.4c2) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_3.5(%self.param: ref %Y) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_3.6(%self.param: ref %struct_type.a.b.095) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_3.7(%self.param: ref %tuple.type.2f4) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_3.8(%self.param: ref %struct_type.a.b.297) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_3.9(%self.param: ref %Z) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_3.10(%self.param: ref %tuple.type.bb4) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc8_16.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc8_16.1 => constants.%T.d9f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%tuple.type.4c2) {
// CHECK:STDOUT:   %T.patt.loc8_16.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc8_16.1 => constants.%tuple.type.4c2
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.9dc
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.9a0
// CHECK:STDOUT:   %w.patt.loc9_15.2 => constants.%w.patt.a80
// CHECK:STDOUT:   %w.var_patt.loc9_3.2 => constants.%w.var_patt.607
// CHECK:STDOUT:   %.loc9_33.2 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc9_46.2 => constants.%inst.struct_access
// CHECK:STDOUT:   %.loc9_55.2 => constants.%inst.tuple_access
// CHECK:STDOUT:   %.loc9_3.5 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc9_3.6 => <not constant>
// CHECK:STDOUT:   %.loc9_3.7 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc9_3.8 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc9_3.9 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc9_3.10 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc9_3.11 => <not constant>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%tuple.type.2f4) {
// CHECK:STDOUT:   %T.patt.loc8_16.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc8_16.1 => constants.%tuple.type.2f4
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.8ea
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.2cd
// CHECK:STDOUT:   %w.patt.loc9_15.2 => constants.%w.patt.e8c
// CHECK:STDOUT:   %w.var_patt.loc9_3.2 => constants.%w.var_patt.61a
// CHECK:STDOUT:   %.loc9_33.2 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc9_46.2 => constants.%inst.temporary_storage.426619.1
// CHECK:STDOUT:   %.loc9_55.2 => constants.%inst.temporary_storage.426619.2
// CHECK:STDOUT:   %.loc9_3.5 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc9_3.6 => <not constant>
// CHECK:STDOUT:   %.loc9_3.7 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc9_3.8 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc9_3.9 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc9_3.10 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc9_3.11 => <not constant>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%tuple.type.bb4) {
// CHECK:STDOUT:   %T.patt.loc8_16.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc8_16.1 => constants.%tuple.type.bb4
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.561
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.8b0
// CHECK:STDOUT:   %w.patt.loc9_15.2 => constants.%w.patt.d74
// CHECK:STDOUT:   %w.var_patt.loc9_3.2 => constants.%w.var_patt.e1e
// CHECK:STDOUT:   %.loc9_33.2 => constants.%inst.splice_block.426619.9
// CHECK:STDOUT:   %.loc9_46.2 => constants.%inst.temporary_storage.426619.3
// CHECK:STDOUT:   %.loc9_55.2 => constants.%inst.temporary_storage.426619.4
// CHECK:STDOUT:   %.loc9_3.5 => constants.%inst.splice_block.426619.10
// CHECK:STDOUT:   %.loc9_3.6 => <not constant>
// CHECK:STDOUT:   %.loc9_3.7 => constants.%inst.splice_block.426619.11
// CHECK:STDOUT:   %.loc9_3.8 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc9_3.9 => constants.%inst.splice_block.426619.12
// CHECK:STDOUT:   %.loc9_3.10 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc9_3.11 => <not constant>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- as.carbon = $as.2
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66dc0.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.d9fe7a.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.e6836e.1: type = pattern_type %T.d9fe7a.1 [template]
// CHECK:STDOUT:   %x.param_patt.488: %pattern_type.e6836e.1 = value_param_pattern [template]
// CHECK:STDOUT:   %x.patt.c5e: %pattern_type.e6836e.1 = wrapper_binding_pattern x, %x.param_patt.488 [template]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %AsI32.type: type = fn_type @AsI32 [concrete]
// CHECK:STDOUT:   %AsI32: %AsI32.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.4b7: <witness> = require_complete_type %T.d9fe7a.1 [template]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %.233: %i32 = splice_inst @AsI32.%.loc6_12.2 [template]
// CHECK:STDOUT:   %.193: %i32 = splice_inst @AsI32.%.loc6_18.3 [template]
// CHECK:STDOUT:   %.2bc: %empty_tuple.type = splice_inst @AsI32.%.loc6_18.5 [template]
// CHECK:STDOUT:   %x.param_patt.051: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.0f7: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt.051 [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %As.type.f78: type = facet_type <@As, @As(%i32)> [concrete]
// CHECK:STDOUT:   %As.impl_witness.731: <witness> = impl_witness @C.as.As.impl.%As.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.98b: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %C.as.As.impl.Convert.type: type = fn_type @C.as.As.impl.Convert [concrete]
// CHECK:STDOUT:   %C.as.As.impl.Convert: %C.as.As.impl.Convert.type = struct_value () [concrete]
// CHECK:STDOUT:   %As.facet: %As.type.f78 = facet_value %C, (%As.impl_witness.731) [concrete]
// CHECK:STDOUT:   %As.WithSelf.Convert.type.f9d: type = fn_type @As.WithSelf.Convert, @As.WithSelf(%i32, %As.facet) [concrete]
// CHECK:STDOUT:   %struct_type.n: type = struct_type {.n: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.31e: <witness> = complete_type_witness %struct_type.n [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %x.param_patt.0f9: %pattern_type.98b = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.953: %pattern_type.98b = wrapper_binding_pattern x, %x.param_patt.0f9 [concrete]
// CHECK:STDOUT:   %inst.specific_inst: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.eed: %i32 = specific_inst @AsI32.%x.ref, @AsI32(%i32)
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.af3: init %i32 = splice_block %Int.as.Copy.impl.Op.call.cc6 {
// CHECK:STDOUT:       %impl.elem0.d40ac3.2: %.14c = impl_witness_access %Copy.impl_witness.2b9, element0 [concrete = %Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:       %bound_method.0e2: <bound method> = bound_method %.eed, %impl.elem0.d40ac3.2
// CHECK:STDOUT:       %specific_fn.edd663.2: <specific function> = specific_function %impl.elem0.d40ac3.2, @Int.as.Copy.impl.Op(%int_32) [concrete = %Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:       %bound_method.907: <bound method> = bound_method %.eed, %specific_fn.edd663.2
// CHECK:STDOUT:       %Int.as.Copy.impl.Op.call.cc6: init %i32 = call %bound_method.907(%.eed)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.74e: type = fn_type_with_self_type %As.WithSelf.Convert.type.f9d, %As.facet [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.169: %i32 = splice_block %.084 {
// CHECK:STDOUT:       %.c98: %C = specific_inst @AsI32.%x.ref, @AsI32(%C)
// CHECK:STDOUT:       %impl.elem0.4cb: %.74e = impl_witness_access %As.impl_witness.731, element0 [concrete = %C.as.As.impl.Convert]
// CHECK:STDOUT:       %bound_method.57b: <bound method> = bound_method %.c98, %impl.elem0.4cb
// CHECK:STDOUT:       %C.as.As.impl.Convert.call: init %i32 = call %bound_method.57b(%.c98)
// CHECK:STDOUT:       %.084: %i32 = value_of_initializer %C.as.As.impl.Convert.call
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.a94: init %i32 = splice_block %Int.as.Copy.impl.Op.call.51e {
// CHECK:STDOUT:       %impl.elem0.d40ac3.1: %.14c = impl_witness_access %Copy.impl_witness.2b9, element0 [concrete = %Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:       %bound_method.672: <bound method> = bound_method %.169, %impl.elem0.d40ac3.1
// CHECK:STDOUT:       %specific_fn.edd663.1: <specific function> = specific_function %impl.elem0.d40ac3.1, @Int.as.Copy.impl.Op(%int_32) [concrete = %Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:       %bound_method.1e0: <bound method> = bound_method %.169, %specific_fn.edd663.1
// CHECK:STDOUT:       %Int.as.Copy.impl.Op.call.51e: init %i32 = call %bound_method.1e0(%.169)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/parts/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %AsI32.decl: %AsI32.type = fn_decl @AsI32 [concrete = constants.%AsI32] {
// CHECK:STDOUT:     %T.patt.loc5_20.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc5_20.2 (constants.%T.patt.f66dc0.1)]
// CHECK:STDOUT:     %x.param_patt.loc5_29.1: @AsI32.%pattern_type (%pattern_type.e6836e.1) = value_param_pattern [template = %x.param_patt.loc5_29.2 (constants.%x.param_patt.488)]
// CHECK:STDOUT:     %x.patt.loc5_29.1: @AsI32.%pattern_type (%pattern_type.e6836e.1) = wrapper_binding_pattern x, %x.param_patt.loc5_29.1 [template = %x.patt.loc5_29.2 (constants.%x.patt.c5e)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc5 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc5: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc5_37: Core.Form = init_form %i32.loc5 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %.loc5_22.1: type = splice_block %.loc5_22.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc5_22.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc5_20.2: type = symbolic_binding T, 0, template [template = %T.loc5_20.1 (constants.%T.d9fe7a.1)]
// CHECK:STDOUT:     %x.param: @AsI32.%T.loc5_20.1 (%T.d9fe7a.1) = value_param call_param0
// CHECK:STDOUT:     %T.ref: type = name_ref T, %T.loc5_20.2 [template = %T.loc5_20.1 (constants.%T.d9fe7a.1)]
// CHECK:STDOUT:     %x: @AsI32.%T.loc5_20.1 (%T.d9fe7a.1) = wrapper_binding x, %x.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AsI32(%T.loc5_20.2: type) {
// CHECK:STDOUT:   %T.patt.loc5_20.2: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc5_20.2 (constants.%T.patt.f66dc0.1)]
// CHECK:STDOUT:   %T.loc5_20.1: type = symbolic_binding T, 0, template [template = %T.loc5_20.1 (constants.%T.d9fe7a.1)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc5_20.1 [template = %pattern_type (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %x.param_patt.loc5_29.2: @AsI32.%pattern_type (%pattern_type.e6836e.1) = value_param_pattern [template = %x.param_patt.loc5_29.2 (constants.%x.param_patt.488)]
// CHECK:STDOUT:   %x.patt.loc5_29.2: @AsI32.%pattern_type (%pattern_type.e6836e.1) = wrapper_binding_pattern x, %x.param_patt.loc5_29.2 [template = %x.patt.loc5_29.2 (constants.%x.patt.c5e)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %T.loc5_20.1 [template = %require_complete (constants.%require_complete.4b7)]
// CHECK:STDOUT:   %.loc6_12.2: <instruction> = convert_action %x.ref, constants.%i32, explicit_as [template]
// CHECK:STDOUT:   %.loc6_12.3: %i32 = splice_inst %.loc6_12.2 [template = %.loc6_12.3 (constants.%.233)]
// CHECK:STDOUT:   %.loc6_18.3: <instruction> = convert_to_category_action %.loc6_12.1, initializing [template]
// CHECK:STDOUT:   %.loc6_18.4: %i32 = splice_inst %.loc6_18.3 [template = %.loc6_18.4 (constants.%.193)]
// CHECK:STDOUT:   %.loc6_18.5: <instruction> = destroy_temporaries_action (%.loc6_18.3, %.loc6_12.2), invalid [template]
// CHECK:STDOUT:   %.loc6_18.6: %empty_tuple.type = splice_inst %.loc6_18.5 [template = %.loc6_18.6 (constants.%.2bc)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @AsI32.%T.loc5_20.1 (%T.d9fe7a.1)) -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref: @AsI32.%T.loc5_20.1 (%T.d9fe7a.1) = name_ref x, %x
// CHECK:STDOUT:     %i32.loc6: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc6_12.1: %i32 = splice_inst %.loc6_12.2 [template = %.loc6_12.3 (constants.%.233)]
// CHECK:STDOUT:     %.loc6_18.1: %i32 = splice_inst %.loc6_18.3 [template = %.loc6_18.4 (constants.%.193)]
// CHECK:STDOUT:     %.loc6_18.2: %empty_tuple.type = splice_inst %.loc6_18.5 [template = %.loc6_18.6 (constants.%.2bc)]
// CHECK:STDOUT:     return %.loc6_18.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AsI32(constants.%T.d9fe7a.1) {
// CHECK:STDOUT:   %T.patt.loc5_20.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc5_20.1 => constants.%T.d9fe7a.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e6836e.1
// CHECK:STDOUT:   %x.param_patt.loc5_29.2 => constants.%x.param_patt.488
// CHECK:STDOUT:   %x.patt.loc5_29.2 => constants.%x.patt.c5e
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AsI32(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc5_20.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc5_20.1 => constants.%i32
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %x.param_patt.loc5_29.2 => constants.%x.param_patt.051
// CHECK:STDOUT:   %x.patt.loc5_29.2 => constants.%x.patt.0f7
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.f8a
// CHECK:STDOUT:   %.loc6_12.2 => constants.%inst.specific_inst
// CHECK:STDOUT:   %.loc6_12.3 => <not constant>
// CHECK:STDOUT:   %.loc6_18.3 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc6_18.4 => <not constant>
// CHECK:STDOUT:   %.loc6_18.5 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc6_18.6 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AsI32(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc5_20.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc5_20.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.98b
// CHECK:STDOUT:   %x.param_patt.loc5_29.2 => constants.%x.param_patt.0f9
// CHECK:STDOUT:   %x.patt.loc5_29.2 => constants.%x.patt.953
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.31e
// CHECK:STDOUT:   %.loc6_12.2 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc6_12.3 => <not constant>
// CHECK:STDOUT:   %.loc6_18.3 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc6_18.4 => <not constant>
// CHECK:STDOUT:   %.loc6_18.5 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc6_18.6 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- as_type.carbon = $as_type
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66dc0.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.d9fe7a.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.e6836e.1: type = pattern_type %T.d9fe7a.1 [template]
// CHECK:STDOUT:   %x.param_patt.488: %pattern_type.e6836e.1 = value_param_pattern [template]
// CHECK:STDOUT:   %x.patt.c5e: %pattern_type.e6836e.1 = wrapper_binding_pattern x, %x.param_patt.488 [template]
// CHECK:STDOUT:   %U.patt.b31: %pattern_type.e48 = symbolic_binding_pattern U, 1, template [template]
// CHECK:STDOUT:   %U.b88: type = symbolic_binding U, 1, template [template]
// CHECK:STDOUT:   %AsType.type: type = fn_type @AsType [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %AsType: %AsType.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.4b7: <witness> = require_complete_type %T.d9fe7a.1 [template]
// CHECK:STDOUT:   %require_complete.162: <witness> = require_complete_type %U.b88 [template]
// CHECK:STDOUT:   %pattern_type.984: type = pattern_type %U.b88 [template]
// CHECK:STDOUT:   %_.patt.b80: %pattern_type.984 = value_binding_pattern _ [template]
// CHECK:STDOUT:   %.fb4: %U.b88 = splice_inst @AsType.%.loc6_16.4 [template]
// CHECK:STDOUT:   %.51f: %U.b88 = splice_inst @AsType.%.loc6_16.6 [template]
// CHECK:STDOUT:   %.9f7: %empty_tuple.type = splice_inst @AsType.%.loc6_16.8 [template]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %x.param_patt.051: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.0f7: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt.051 [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %As.type.f78: type = facet_type <@As, @As(%i32)> [concrete]
// CHECK:STDOUT:   %As.impl_witness.731: <witness> = impl_witness @C.as.As.impl.%As.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.98b: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %C.as.As.impl.Convert.type: type = fn_type @C.as.As.impl.Convert [concrete]
// CHECK:STDOUT:   %C.as.As.impl.Convert: %C.as.As.impl.Convert.type = struct_value () [concrete]
// CHECK:STDOUT:   %As.facet: %As.type.f78 = facet_value %C, (%As.impl_witness.731) [concrete]
// CHECK:STDOUT:   %As.WithSelf.Convert.type.f9d: type = fn_type @As.WithSelf.Convert, @As.WithSelf(%i32, %As.facet) [concrete]
// CHECK:STDOUT:   %struct_type.n: type = struct_type {.n: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.31e: <witness> = complete_type_witness %struct_type.n [concrete]
// CHECK:STDOUT:   %x.param_patt.0f9: %pattern_type.98b = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.953: %pattern_type.98b = wrapper_binding_pattern x, %x.param_patt.0f9 [concrete]
// CHECK:STDOUT:   %_.patt.126: %pattern_type.d94 = value_binding_pattern _ [concrete]
// CHECK:STDOUT:   %inst.specific_inst: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.709: %i32 = specific_inst @AsType.%x.ref, @AsType(%i32, %i32)
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.fce: %i32 = splice_block %.709 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.74e: type = fn_type_with_self_type %As.WithSelf.Convert.type.f9d, %As.facet [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.a16: %i32 = splice_block %.a3f {
// CHECK:STDOUT:       %.626: %C = specific_inst @AsType.%x.ref, @AsType(%C, %i32)
// CHECK:STDOUT:       %impl.elem0.4cb: %.74e = impl_witness_access %As.impl_witness.731, element0 [concrete = %C.as.As.impl.Convert]
// CHECK:STDOUT:       %bound_method: <bound method> = bound_method %.626, %impl.elem0.4cb
// CHECK:STDOUT:       %C.as.As.impl.Convert.call: init %i32 = call %bound_method(%.626)
// CHECK:STDOUT:       %.a3f: %i32 = value_of_initializer %C.as.As.impl.Convert.call
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.27a: %i32 = splice_block %.a16 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %AsType.decl: %AsType.type = fn_decl @AsType [concrete = constants.%AsType] {
// CHECK:STDOUT:     %T.patt.loc5_21.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc5_21.2 (constants.%T.patt.f66dc0.1)]
// CHECK:STDOUT:     %x.param_patt.loc5_30.1: @AsType.%pattern_type.loc5 (%pattern_type.e6836e.1) = value_param_pattern [template = %x.param_patt.loc5_30.2 (constants.%x.param_patt.488)]
// CHECK:STDOUT:     %x.patt.loc5_30.1: @AsType.%pattern_type.loc5 (%pattern_type.e6836e.1) = wrapper_binding_pattern x, %x.param_patt.loc5_30.1 [template = %x.patt.loc5_30.2 (constants.%x.patt.c5e)]
// CHECK:STDOUT:     %U.patt.loc5_45.1: %pattern_type.e48 = symbolic_binding_pattern U, 1, template [template = %U.patt.loc5_45.2 (constants.%U.patt.b31)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc5_23.1: type = splice_block %.loc5_23.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen.loc5_21: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc5_23.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc5_21.2: type = symbolic_binding T, 0, template [template = %T.loc5_21.1 (constants.%T.d9fe7a.1)]
// CHECK:STDOUT:     %x.param: @AsType.%T.loc5_21.1 (%T.d9fe7a.1) = value_param call_param0
// CHECK:STDOUT:     %T.ref: type = name_ref T, %T.loc5_21.2 [template = %T.loc5_21.1 (constants.%T.d9fe7a.1)]
// CHECK:STDOUT:     %x: @AsType.%T.loc5_21.1 (%T.d9fe7a.1) = wrapper_binding x, %x.param
// CHECK:STDOUT:     %.loc5_47.1: type = splice_block %.loc5_47.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen.loc5_45: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc5_47.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %U.loc5_45.2: type = symbolic_binding U, 1, template [template = %U.loc5_45.1 (constants.%U.b88)]
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AsType(%T.loc5_21.2: type, %U.loc5_45.2: type) {
// CHECK:STDOUT:   %T.patt.loc5_21.2: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc5_21.2 (constants.%T.patt.f66dc0.1)]
// CHECK:STDOUT:   %T.loc5_21.1: type = symbolic_binding T, 0, template [template = %T.loc5_21.1 (constants.%T.d9fe7a.1)]
// CHECK:STDOUT:   %pattern_type.loc5: type = pattern_type %T.loc5_21.1 [template = %pattern_type.loc5 (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %x.param_patt.loc5_30.2: @AsType.%pattern_type.loc5 (%pattern_type.e6836e.1) = value_param_pattern [template = %x.param_patt.loc5_30.2 (constants.%x.param_patt.488)]
// CHECK:STDOUT:   %x.patt.loc5_30.2: @AsType.%pattern_type.loc5 (%pattern_type.e6836e.1) = wrapper_binding_pattern x, %x.param_patt.loc5_30.2 [template = %x.patt.loc5_30.2 (constants.%x.patt.c5e)]
// CHECK:STDOUT:   %U.patt.loc5_45.2: %pattern_type.e48 = symbolic_binding_pattern U, 1, template [template = %U.patt.loc5_45.2 (constants.%U.patt.b31)]
// CHECK:STDOUT:   %U.loc5_45.1: type = symbolic_binding U, 1, template [template = %U.loc5_45.1 (constants.%U.b88)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc5: <witness> = require_complete_type %T.loc5_21.1 [template = %require_complete.loc5 (constants.%require_complete.4b7)]
// CHECK:STDOUT:   %require_complete.loc6: <witness> = require_complete_type %U.loc5_45.1 [template = %require_complete.loc6 (constants.%require_complete.162)]
// CHECK:STDOUT:   %pattern_type.loc6: type = pattern_type %U.loc5_45.1 [template = %pattern_type.loc6 (constants.%pattern_type.984)]
// CHECK:STDOUT:   %_.patt.loc6_8.2: @AsType.%pattern_type.loc6 (%pattern_type.984) = value_binding_pattern _ [template = %_.patt.loc6_8.2 (constants.%_.patt.b80)]
// CHECK:STDOUT:   %.loc6_16.4: <instruction> = convert_action %x.ref, %U.loc5_45.1, explicit_as [template]
// CHECK:STDOUT:   %.loc6_16.5: @AsType.%U.loc5_45.1 (%U.b88) = splice_inst %.loc6_16.4 [template = %.loc6_16.5 (constants.%.fb4)]
// CHECK:STDOUT:   %.loc6_16.6: <instruction> = convert_to_value_action %.loc6_16.1, %U.loc5_45.1 [template]
// CHECK:STDOUT:   %.loc6_16.7: @AsType.%U.loc5_45.1 (%U.b88) = splice_inst %.loc6_16.6 [template = %.loc6_16.7 (constants.%.51f)]
// CHECK:STDOUT:   %.loc6_16.8: <instruction> = destroy_temporaries_action (%.loc6_16.6, %.loc6_16.4), invalid [template]
// CHECK:STDOUT:   %.loc6_16.9: %empty_tuple.type = splice_inst %.loc6_16.8 [template = %.loc6_16.9 (constants.%.9f7)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @AsType.%T.loc5_21.1 (%T.d9fe7a.1)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref: @AsType.%T.loc5_21.1 (%T.d9fe7a.1) = name_ref x, %x
// CHECK:STDOUT:     %U.ref.loc6_19: type = name_ref U, %U.loc5_45.2 [template = %U.loc5_45.1 (constants.%U.b88)]
// CHECK:STDOUT:     %.loc6_16.1: @AsType.%U.loc5_45.1 (%U.b88) = splice_inst %.loc6_16.4 [template = %.loc6_16.5 (constants.%.fb4)]
// CHECK:STDOUT:     %.loc6_16.2: @AsType.%U.loc5_45.1 (%U.b88) = splice_inst %.loc6_16.6 [template = %.loc6_16.7 (constants.%.51f)]
// CHECK:STDOUT:     %U.ref.loc6_10: type = name_ref U, %U.loc5_45.2 [template = %U.loc5_45.1 (constants.%U.b88)]
// CHECK:STDOUT:     %_: @AsType.%U.loc5_45.1 (%U.b88) = wrapper_binding _, %.loc6_16.2
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %_.patt.loc6_8.1: @AsType.%pattern_type.loc6 (%pattern_type.984) = value_binding_pattern _ [template = %_.patt.loc6_8.2 (constants.%_.patt.b80)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc6_16.3: %empty_tuple.type = splice_inst %.loc6_16.8 [template = %.loc6_16.9 (constants.%.9f7)]
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AsType(constants.%T.d9fe7a.1, constants.%U.b88) {
// CHECK:STDOUT:   %T.patt.loc5_21.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc5_21.1 => constants.%T.d9fe7a.1
// CHECK:STDOUT:   %pattern_type.loc5 => constants.%pattern_type.e6836e.1
// CHECK:STDOUT:   %x.param_patt.loc5_30.2 => constants.%x.param_patt.488
// CHECK:STDOUT:   %x.patt.loc5_30.2 => constants.%x.patt.c5e
// CHECK:STDOUT:   %U.patt.loc5_45.2 => constants.%U.patt.b31
// CHECK:STDOUT:   %U.loc5_45.1 => constants.%U.b88
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AsType(constants.%i32, constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc5_21.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc5_21.1 => constants.%i32
// CHECK:STDOUT:   %pattern_type.loc5 => constants.%pattern_type.d94
// CHECK:STDOUT:   %x.param_patt.loc5_30.2 => constants.%x.param_patt.051
// CHECK:STDOUT:   %x.patt.loc5_30.2 => constants.%x.patt.0f7
// CHECK:STDOUT:   %U.patt.loc5_45.2 => constants.%U.patt.b31
// CHECK:STDOUT:   %U.loc5_45.1 => constants.%i32
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc5 => constants.%complete_type.f8a
// CHECK:STDOUT:   %require_complete.loc6 => constants.%complete_type.f8a
// CHECK:STDOUT:   %pattern_type.loc6 => constants.%pattern_type.d94
// CHECK:STDOUT:   %_.patt.loc6_8.2 => constants.%_.patt.126
// CHECK:STDOUT:   %.loc6_16.4 => constants.%inst.specific_inst
// CHECK:STDOUT:   %.loc6_16.5 => <not constant>
// CHECK:STDOUT:   %.loc6_16.6 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc6_16.7 => <not constant>
// CHECK:STDOUT:   %.loc6_16.8 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc6_16.9 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AsType(constants.%C, constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc5_21.2 => constants.%T.patt.f66dc0.1
// CHECK:STDOUT:   %T.loc5_21.1 => constants.%C
// CHECK:STDOUT:   %pattern_type.loc5 => constants.%pattern_type.98b
// CHECK:STDOUT:   %x.param_patt.loc5_30.2 => constants.%x.param_patt.0f9
// CHECK:STDOUT:   %x.patt.loc5_30.2 => constants.%x.patt.953
// CHECK:STDOUT:   %U.patt.loc5_45.2 => constants.%U.patt.b31
// CHECK:STDOUT:   %U.loc5_45.1 => constants.%i32
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc5 => constants.%complete_type.31e
// CHECK:STDOUT:   %require_complete.loc6 => constants.%complete_type.f8a
// CHECK:STDOUT:   %pattern_type.loc6 => constants.%pattern_type.d94
// CHECK:STDOUT:   %_.patt.loc6_8.2 => constants.%_.patt.126
// CHECK:STDOUT:   %.loc6_16.4 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc6_16.5 => <not constant>
// CHECK:STDOUT:   %.loc6_16.6 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc6_16.7 => <not constant>
// CHECK:STDOUT:   %.loc6_16.8 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc6_16.9 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- splice_inst_storage_arg.carbon = $splice_inst_storage_arg
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %B: type = class_type @B [concrete]
// CHECK:STDOUT:   %B.MakeB.type: type = fn_type @B.MakeB [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %B.MakeB: %B.MakeB.type = struct_value () [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %A.type: type = parameterized_class_name_type @A [concrete]
// CHECK:STDOUT:   %A.generic: %A.type = struct_value () [concrete]
// CHECK:STDOUT:   %A.31c: type = class_type @A, @A(%T.d9f) [template]
// CHECK:STDOUT:   %.00d: type = type_of_inst @A.MakeA.%.loc12_20.1 [template]
// CHECK:STDOUT:   %.043: %.00d = splice_inst @A.MakeA.%.loc12_20.1 [template]
// CHECK:STDOUT:   %.942bfe.1: type = splice_inst @A.MakeA.%.loc12_20.4 [template]
// CHECK:STDOUT:   %.937168.1: Core.Form = init_form %.942bfe.1 [template]
// CHECK:STDOUT:   %pattern_type.23a627.1: type = pattern_type %.942bfe.1 [template]
// CHECK:STDOUT:   %return.param_patt.4b4594.1: %pattern_type.23a627.1 = out_param_pattern [template]
// CHECK:STDOUT:   %return.patt.f148c7.1: %pattern_type.23a627.1 = return_slot_pattern %return.param_patt.4b4594.1, %.942bfe.1 [template]
// CHECK:STDOUT:   %.33e: <instruction> = call_action (%A.generic, %T.d9f), false [template]
// CHECK:STDOUT:   %.3d7: type = type_of_inst %.33e [template]
// CHECK:STDOUT:   %.a34: %.3d7 = splice_inst %.33e [template]
// CHECK:STDOUT:   %.80d: <instruction> = convert_to_value_action %.a34, type [template]
// CHECK:STDOUT:   %.942bfe.2: type = splice_inst %.80d [template]
// CHECK:STDOUT:   %.937168.2: Core.Form = init_form %.942bfe.2 [template]
// CHECK:STDOUT:   %pattern_type.23a627.2: type = pattern_type %.942bfe.2 [template]
// CHECK:STDOUT:   %return.param_patt.4b4594.2: %pattern_type.23a627.2 = out_param_pattern [template]
// CHECK:STDOUT:   %return.patt.f148c7.2: %pattern_type.23a627.2 = return_slot_pattern %return.param_patt.4b4594.2, %.942bfe.2 [template]
// CHECK:STDOUT:   %A.MakeA.type.55c: type = fn_type @A.MakeA, @A(%T.d9f) [template]
// CHECK:STDOUT:   %A.MakeA.a36: %A.MakeA.type.55c = struct_value () [template]
// CHECK:STDOUT:   %require_complete.4b7: <witness> = require_complete_type %T.d9f [template]
// CHECK:STDOUT:   %A.elem.d22: type = unbound_element_type %A.31c, %T.d9f [template]
// CHECK:STDOUT:   %struct_type.field.0c1: type = struct_type {.field: %T.d9f} [template]
// CHECK:STDOUT:   %complete_type.ed0: <witness> = complete_type_witness %struct_type.field.0c1 [template]
// CHECK:STDOUT:   %require_complete.a9b: <witness> = require_complete_type %.942bfe.1 [template]
// CHECK:STDOUT:   %.a08: type = type_of_inst @A.MakeA.%MakeB [template]
// CHECK:STDOUT:   %.5c2: %.a08 = splice_inst @A.MakeA.%MakeB [template]
// CHECK:STDOUT:   %.308: type = type_of_inst @A.MakeA.%.loc13_30.3 [template]
// CHECK:STDOUT:   %.151: %.308 = splice_inst @A.MakeA.%.loc13_30.3 [template]
// CHECK:STDOUT:   %struct_type.field.8e0: type = struct_type {.field: %.308} [template]
// CHECK:STDOUT:   %struct: %struct_type.field.8e0 = struct_value (%.151) [template]
// CHECK:STDOUT:   %.ecf: %.942bfe.1 = splice_inst @A.MakeA.%.loc13_32.3 [template]
// CHECK:STDOUT:   %.ebe: %empty_tuple.type = splice_inst @A.MakeA.%.loc13_32.5 [template]
// CHECK:STDOUT:   %A.7d2f7e.1: type = class_type @A, @A(%B) [concrete]
// CHECK:STDOUT:   %A.MakeA.type.b8d: type = fn_type @A.MakeA, @A(%B) [concrete]
// CHECK:STDOUT:   %A.MakeA.0af: %A.MakeA.type.b8d = struct_value () [concrete]
// CHECK:STDOUT:   %A.elem.77c: type = unbound_element_type %A.7d2f7e.1, %B [concrete]
// CHECK:STDOUT:   %struct_type.field.8fb: type = struct_type {.field: %B} [concrete]
// CHECK:STDOUT:   %complete_type.08c: <witness> = complete_type_witness %struct_type.field.8fb [concrete]
// CHECK:STDOUT:   %inst.class_type: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %A.7d2f7e.2: type = class_type @A, @A(%B) [concrete = %A.7d2f7e.1]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.96a: type = splice_block %A.7d2f7e.1 [concrete = %A.7d2f7e.1] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.0dd: Core.Form = init_form %A.7d2f7e.1 [concrete]
// CHECK:STDOUT:   %pattern_type.709: type = pattern_type %A.7d2f7e.1 [concrete]
// CHECK:STDOUT:   %return.param_patt.a31: %pattern_type.709 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.dae: %pattern_type.709 = return_slot_pattern %return.param_patt.a31, %A.7d2f7e.1 [concrete]
// CHECK:STDOUT:   %A.MakeA.specific_fn: <specific function> = specific_function %A.MakeA.0af, @A.MakeA(%B) [concrete]
// CHECK:STDOUT:   %inst.name_ref: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %MakeB.ref: %B.MakeB.type = name_ref MakeB, @B.%B.MakeB.decl [concrete = %B.MakeB]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.b7a: init %B = splice_block %B.MakeB.call {
// CHECK:STDOUT:       %.0d6: ref %B = splice_block %.6ab {
// CHECK:STDOUT:         %.328: ref %A.7d2f7e.1 = specific_inst @A.MakeA.%return.param, @A.MakeA(%B)
// CHECK:STDOUT:         %.6ab: ref %B = class_element_access %.328, element0
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %B.MakeB.call: init %B to %.0d6 = call %B.MakeB()
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.d6e: init %A.7d2f7e.1 = splice_block %.f1e {
// CHECK:STDOUT:       %.704: %struct_type.field.8fb = specific_inst @A.MakeA.%.loc13_31, @A.MakeA(%B)
// CHECK:STDOUT:       %.528: init %B = specific_inst @A.MakeA.%.loc13_30.2, @A.MakeA(%B)
// CHECK:STDOUT:       %.f1e: init %A.7d2f7e.1 to %.328 = class_init (%.528)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @A(%T.loc10_19.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %A.MakeA.type: type = fn_type @A.MakeA, @A(%T.loc10_19.1) [template = %A.MakeA.type (constants.%A.MakeA.type.55c)]
// CHECK:STDOUT:   %A.MakeA: @A.%A.MakeA.type (%A.MakeA.type.55c) = struct_value () [template = %A.MakeA (constants.%A.MakeA.a36)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     %A.MakeA.decl: @A.%A.MakeA.type (%A.MakeA.type.55c) = fn_decl @A.MakeA [template = @A.%A.MakeA (constants.%A.MakeA.a36)] {
// CHECK:STDOUT:       %return.param_patt.loc12_20.1: @A.MakeA.%pattern_type (%pattern_type.23a627.1) = out_param_pattern [template = %return.param_patt.loc12_20.2 (constants.%return.param_patt.4b4594.1)]
// CHECK:STDOUT:       %return.patt.loc12_14.1: @A.MakeA.%pattern_type (%pattern_type.23a627.1) = return_slot_pattern %return.param_patt.loc12_20.1, %.loc12_20.9 [template = %return.patt.loc12_14.2 (constants.%return.patt.f148c7.1)]
// CHECK:STDOUT:     } {
// CHECK:STDOUT:       %A.ref: %A.type = name_ref A, file.%A.decl [concrete = constants.%A.generic]
// CHECK:STDOUT:       %.loc12_19: type = specific_constant @A.%T.loc10_19.2, @A(constants.%T.d9f) [template = %T (constants.%T.d9f)]
// CHECK:STDOUT:       %T.ref.loc12: type = name_ref T, %.loc12_19 [template = %T (constants.%T.d9f)]
// CHECK:STDOUT:       %.loc12_20.7: type = type_of_inst %.loc12_20.1 [template = %.loc12_20.2 (constants.%.00d)]
// CHECK:STDOUT:       %.loc12_20.8: @A.MakeA.%.loc12_20.2 (%.00d) = splice_inst %.loc12_20.1 [template = %.loc12_20.3 (constants.%.043)]
// CHECK:STDOUT:       %.loc12_20.9: type = splice_inst %.loc12_20.4 [template = %.loc12_20.5 (constants.%.942bfe.1)]
// CHECK:STDOUT:       %.loc12_20.10: Core.Form = init_form %.loc12_20.9 [template = %.loc12_20.6 (constants.%.937168.1)]
// CHECK:STDOUT:       %return.param: ref @A.MakeA.%.loc12_20.5 (%.942bfe.1) = out_param call_param0
// CHECK:STDOUT:       %return: ref @A.MakeA.%.loc12_20.5 (%.942bfe.1) = return_slot %return.param
// CHECK:STDOUT:     }
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     complete_type_witness = %complete_type.loc18_1.1
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%A.31c
// CHECK:STDOUT:     .A = <poisoned>
// CHECK:STDOUT:     .T = <poisoned>
// CHECK:STDOUT:     .MakeA = %A.MakeA.decl
// CHECK:STDOUT:     .field = %field_decl
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @A.MakeA(@A.%T.loc10_19.2: type) {
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0, template [template = %T (constants.%T.d9f)]
// CHECK:STDOUT:   %.loc12_20.1: <instruction> = call_action (%A.ref, %T.ref.loc12), false [template]
// CHECK:STDOUT:   %.loc12_20.2: type = type_of_inst %.loc12_20.1 [template = %.loc12_20.2 (constants.%.00d)]
// CHECK:STDOUT:   %.loc12_20.3: @A.MakeA.%.loc12_20.2 (%.00d) = splice_inst %.loc12_20.1 [template = %.loc12_20.3 (constants.%.043)]
// CHECK:STDOUT:   %.loc12_20.4: <instruction> = convert_to_value_action %.loc12_20.8, type [template]
// CHECK:STDOUT:   %.loc12_20.5: type = splice_inst %.loc12_20.4 [template = %.loc12_20.5 (constants.%.942bfe.1)]
// CHECK:STDOUT:   %.loc12_20.6: Core.Form = init_form %.loc12_20.5 [template = %.loc12_20.6 (constants.%.937168.1)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %.loc12_20.5 [template = %pattern_type (constants.%pattern_type.23a627.1)]
// CHECK:STDOUT:   %return.param_patt.loc12_20.2: @A.MakeA.%pattern_type (%pattern_type.23a627.1) = out_param_pattern [template = %return.param_patt.loc12_20.2 (constants.%return.param_patt.4b4594.1)]
// CHECK:STDOUT:   %return.patt.loc12_14.2: @A.MakeA.%pattern_type (%pattern_type.23a627.1) = return_slot_pattern %return.param_patt.loc12_20.2, %.loc12_20.5 [template = %return.patt.loc12_14.2 (constants.%return.patt.f148c7.1)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %.loc12_20.5 [template = %require_complete (constants.%require_complete.a9b)]
// CHECK:STDOUT:   %MakeB: <instruction> = access_member_action %T.ref.loc13, MakeB [template]
// CHECK:STDOUT:   %.loc13_23.3: type = type_of_inst %MakeB [template = %.loc13_23.3 (constants.%.a08)]
// CHECK:STDOUT:   %.loc13_23.4: @A.MakeA.%.loc13_23.3 (%.a08) = splice_inst %MakeB [template = %.loc13_23.4 (constants.%.5c2)]
// CHECK:STDOUT:   %.loc13_30.3: <instruction> = call_action (%.loc13_23.2), false [template]
// CHECK:STDOUT:   %.loc13_30.4: type = type_of_inst %.loc13_30.3 [template = %.loc13_30.4 (constants.%.308)]
// CHECK:STDOUT:   %.loc13_30.5: @A.MakeA.%.loc13_30.4 (%.308) = splice_inst %.loc13_30.3 [template = %.loc13_30.5 (constants.%.151)]
// CHECK:STDOUT:   %struct_type.field: type = struct_type {.field: @A.MakeA.%.loc13_30.4 (%.308)} [template = %struct_type.field (constants.%struct_type.field.8e0)]
// CHECK:STDOUT:   %struct: @A.MakeA.%struct_type.field (%struct_type.field.8e0) = struct_value (%.loc13_30.5) [template = %struct (constants.%struct)]
// CHECK:STDOUT:   %.loc13_32.3: <instruction> = initialize_action %.loc13_31, %.loc12_20.5, %return.param, none, false [template]
// CHECK:STDOUT:   %.loc13_32.4: @A.MakeA.%.loc12_20.5 (%.942bfe.1) = splice_inst %.loc13_32.3 [template = %.loc13_32.4 (constants.%.ecf)]
// CHECK:STDOUT:   %.loc13_32.5: <instruction> = destroy_temporaries_action (%.loc13_32.3, %.loc13_30.3, %MakeB), invalid [template]
// CHECK:STDOUT:   %.loc13_32.6: %empty_tuple.type = splice_inst %.loc13_32.5 [template = %.loc13_32.6 (constants.%.ebe)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() -> out %return.param: @A.MakeA.%.loc12_20.5 (%.942bfe.1) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %.loc13_22: type = specific_constant @A.%T.loc10_19.2, @A(constants.%T.d9f) [template = %T (constants.%T.d9f)]
// CHECK:STDOUT:     %T.ref.loc13: type = name_ref T, %.loc13_22 [template = %T (constants.%T.d9f)]
// CHECK:STDOUT:     %.loc13_23.1: type = type_of_inst %MakeB [template = %.loc13_23.3 (constants.%.a08)]
// CHECK:STDOUT:     %.loc13_23.2: @A.MakeA.%.loc13_23.3 (%.a08) = splice_inst %MakeB [template = %.loc13_23.4 (constants.%.5c2)]
// CHECK:STDOUT:     %.loc13_30.1: type = type_of_inst %.loc13_30.3 [template = %.loc13_30.4 (constants.%.308)]
// CHECK:STDOUT:     %.loc13_30.2: @A.MakeA.%.loc13_30.4 (%.308) = splice_inst %.loc13_30.3 [template = %.loc13_30.5 (constants.%.151)]
// CHECK:STDOUT:     %.loc13_31: @A.MakeA.%struct_type.field (%struct_type.field.8e0) = struct_literal (%.loc13_30.2) [template = %struct (constants.%struct)]
// CHECK:STDOUT:     %.loc13_32.1: @A.MakeA.%.loc12_20.5 (%.942bfe.1) = splice_inst %.loc13_32.3 [template = %.loc13_32.4 (constants.%.ecf)]
// CHECK:STDOUT:     %.loc13_32.2: %empty_tuple.type = splice_inst %.loc13_32.5 [template = %.loc13_32.6 (constants.%.ebe)]
// CHECK:STDOUT:     return %.loc13_32.1 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %A.ref: %A.type = name_ref A, file.%A.decl [concrete = constants.%A.generic]
// CHECK:STDOUT:   %B.ref: type = name_ref B, file.%B.decl [concrete = constants.%B]
// CHECK:STDOUT:   %A: type = class_type @A, @A(constants.%B) [concrete = constants.%A.7d2f7e.1]
// CHECK:STDOUT:   %.loc22_7: %A.MakeA.type.b8d = specific_constant @A.%A.MakeA.decl, @A(constants.%B) [concrete = constants.%A.MakeA.0af]
// CHECK:STDOUT:   %MakeA.ref: %A.MakeA.type.b8d = name_ref MakeA, %.loc22_7 [concrete = constants.%A.MakeA.0af]
// CHECK:STDOUT:   %A.MakeA.specific_fn: <specific function> = specific_function %MakeA.ref, @A.MakeA(constants.%B) [concrete = constants.%A.MakeA.specific_fn]
// CHECK:STDOUT:   %.loc22_14.1: ref %A.7d2f7e.1 = temporary_storage
// CHECK:STDOUT:   %A.MakeA.call: init %A.7d2f7e.1 to %.loc22_14.1 = call %A.MakeA.specific_fn()
// CHECK:STDOUT:   %.loc22_14.2: ref %A.7d2f7e.1 = temporary %.loc22_14.1, %A.MakeA.call
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_14.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_14.2(%self.param: ref %B) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_14.3(%self.param: ref %struct_type.field.8fb) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_14.4(%self.param: ref %A.7d2f7e.1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc10_19.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc10_19.1 => constants.%T.d9f
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %A.MakeA.type => constants.%A.MakeA.type.55c
// CHECK:STDOUT:   %A.MakeA => constants.%A.MakeA.a36
// CHECK:STDOUT:   %require_complete => constants.%require_complete.4b7
// CHECK:STDOUT:   %A => constants.%A.31c
// CHECK:STDOUT:   %A.elem => constants.%A.elem.d22
// CHECK:STDOUT:   %struct_type.field => constants.%struct_type.field.0c1
// CHECK:STDOUT:   %complete_type.loc18_1.2 => constants.%complete_type.ed0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.MakeA(constants.%T.d9f) {
// CHECK:STDOUT:   %T => constants.%T.d9f
// CHECK:STDOUT:   %.loc12_20.1 => constants.%.33e
// CHECK:STDOUT:   %.loc12_20.2 => constants.%.3d7
// CHECK:STDOUT:   %.loc12_20.3 => constants.%.a34
// CHECK:STDOUT:   %.loc12_20.4 => constants.%.80d
// CHECK:STDOUT:   %.loc12_20.5 => constants.%.942bfe.2
// CHECK:STDOUT:   %.loc12_20.6 => constants.%.937168.2
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.23a627.2
// CHECK:STDOUT:   %return.param_patt.loc12_20.2 => constants.%return.param_patt.4b4594.2
// CHECK:STDOUT:   %return.patt.loc12_14.2 => constants.%return.patt.f148c7.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A(constants.%B) {
// CHECK:STDOUT:   %T.patt.loc10_19.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc10_19.1 => constants.%B
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %A.MakeA.type => constants.%A.MakeA.type.b8d
// CHECK:STDOUT:   %A.MakeA => constants.%A.MakeA.0af
// CHECK:STDOUT:   %require_complete => constants.%complete_type.357
// CHECK:STDOUT:   %A => constants.%A.7d2f7e.1
// CHECK:STDOUT:   %A.elem => constants.%A.elem.77c
// CHECK:STDOUT:   %struct_type.field => constants.%struct_type.field.8fb
// CHECK:STDOUT:   %complete_type.loc18_1.2 => constants.%complete_type.08c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.MakeA(constants.%B) {
// CHECK:STDOUT:   %T => constants.%B
// CHECK:STDOUT:   %.loc12_20.1 => constants.%inst.class_type
// CHECK:STDOUT:   %.loc12_20.2 => type
// CHECK:STDOUT:   %.loc12_20.3 => constants.%A.7d2f7e.1
// CHECK:STDOUT:   %.loc12_20.4 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc12_20.5 => constants.%A.7d2f7e.1
// CHECK:STDOUT:   %.loc12_20.6 => constants.%.0dd
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.709
// CHECK:STDOUT:   %return.param_patt.loc12_20.2 => constants.%return.param_patt.a31
// CHECK:STDOUT:   %return.patt.loc12_14.2 => constants.%return.patt.dae
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.08c
// CHECK:STDOUT:   %MakeB => constants.%inst.name_ref
// CHECK:STDOUT:   %.loc13_23.3 => constants.%B.MakeB.type
// CHECK:STDOUT:   %.loc13_23.4 => constants.%B.MakeB
// CHECK:STDOUT:   %.loc13_30.3 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc13_30.4 => constants.%B
// CHECK:STDOUT:   %.loc13_30.5 => <not constant>
// CHECK:STDOUT:   %struct_type.field => constants.%struct_type.field.8fb
// CHECK:STDOUT:   %struct => <not constant>
// CHECK:STDOUT:   %.loc13_32.3 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc13_32.4 => <not constant>
// CHECK:STDOUT:   %.loc13_32.5 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc13_32.6 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- initialize_from_template_method_call.carbon = $initialize_from_template_method_call
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %B: type = class_type @B [concrete]
// CHECK:STDOUT:   %B.MakeB.type: type = fn_type @B.MakeB [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %B.MakeB: %B.MakeB.type = struct_value () [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %A: type = class_type @A [concrete]
// CHECK:STDOUT:   %A.elem: type = unbound_element_type %A, %B [concrete]
// CHECK:STDOUT:   %struct_type.field.8fb: type = struct_type {.field: %B} [concrete]
// CHECK:STDOUT:   %complete_type.08c: <witness> = complete_type_witness %struct_type.field.8fb [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %.cbf: Core.Form = init_form %A [concrete]
// CHECK:STDOUT:   %pattern_type.9ef: type = pattern_type %A [concrete]
// CHECK:STDOUT:   %return.param_patt.f0c: %pattern_type.9ef = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.a6d: %pattern_type.9ef = return_slot_pattern %return.param_patt.f0c, %A [concrete]
// CHECK:STDOUT:   %MakeA.type: type = fn_type @MakeA [concrete]
// CHECK:STDOUT:   %MakeA: %MakeA.type = struct_value () [concrete]
// CHECK:STDOUT:   %.a08: type = type_of_inst @MakeA.%MakeB [template]
// CHECK:STDOUT:   %.5c2: %.a08 = splice_inst @MakeA.%MakeB [template]
// CHECK:STDOUT:   %.308: type = type_of_inst @MakeA.%.loc17_23.3 [template]
// CHECK:STDOUT:   %.151: %.308 = splice_inst @MakeA.%.loc17_23.3 [template]
// CHECK:STDOUT:   %struct_type.field.8e0: type = struct_type {.field: %.308} [template]
// CHECK:STDOUT:   %struct: %struct_type.field.8e0 = struct_value (%.151) [template]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.a21: ref <instruction> = splice_block %.f4aa6f.2 {
// CHECK:STDOUT:       %.f4aa6f.2: ref %B = class_element_access @MakeA.%return.param, element0
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.914: %B = splice_inst @MakeA.%.loc18_4.5 [template]
// CHECK:STDOUT:   %A.val: %A = struct_value (%.914) [template]
// CHECK:STDOUT:   %.d47: %empty_tuple.type = splice_inst @MakeA.%.loc18_4.7 [template]
// CHECK:STDOUT:   %Run.type: type = fn_type @Run [concrete]
// CHECK:STDOUT:   %Run: %Run.type = struct_value () [concrete]
// CHECK:STDOUT:   %MakeA.specific_fn: <specific function> = specific_function %MakeA, @MakeA(%B) [concrete]
// CHECK:STDOUT:   %inst.name_ref: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %MakeB.ref: %B.MakeB.type = name_ref MakeB, @B.%B.MakeB.decl [concrete = %B.MakeB]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.649: init %B = splice_block %B.MakeB.call {
// CHECK:STDOUT:       %.f4aa6f.1: ref %B = class_element_access @MakeA.%return.param, element0
// CHECK:STDOUT:       %B.MakeB.call: init %B to %.f4aa6f.1 = call %B.MakeB()
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.181: init %B = splice_block %.649 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %A.decl: type = class_decl @A [concrete = constants.%A] {} {}
// CHECK:STDOUT:   %MakeA.decl: %MakeA.type = fn_decl @MakeA [concrete = constants.%MakeA] {
// CHECK:STDOUT:     %T.patt.loc15_20.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc15_20.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.9ef = out_param_pattern [concrete = constants.%return.param_patt.f0c]
// CHECK:STDOUT:     %return.patt: %pattern_type.9ef = return_slot_pattern %return.param_patt, %A.ref [concrete = constants.%return.patt.a6d]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %A.ref: type = name_ref A, file.%A.decl [concrete = constants.%A]
// CHECK:STDOUT:     %.loc15_31: Core.Form = init_form %A.ref [concrete = constants.%.cbf]
// CHECK:STDOUT:     %.loc15_22.1: type = splice_block %.loc15_22.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc15_22.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc15_20.2: type = symbolic_binding T, 0, template [template = %T.loc15_20.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %return.param: ref %A = out_param call_param0
// CHECK:STDOUT:     %return: ref %A = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Run.decl: %Run.type = fn_decl @Run [concrete = constants.%Run] {} {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @A {
// CHECK:STDOUT:   %field_decl: %A.elem = field_decl field, element0, %B.ref [concrete] in {
// CHECK:STDOUT:     %B.ref: type = name_ref B, file.%B.decl [concrete = constants.%B]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.field.8fb [concrete = constants.%complete_type.08c]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%A
// CHECK:STDOUT:   .B = <poisoned>
// CHECK:STDOUT:   .field = %field_decl
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @MakeA(%T.loc15_20.2: type) {
// CHECK:STDOUT:   %T.patt.loc15_20.2: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc15_20.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc15_20.1: type = symbolic_binding T, 0, template [template = %T.loc15_20.1 (constants.%T.d9f)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %MakeB: <instruction> = access_member_action %T.ref, MakeB [template]
// CHECK:STDOUT:   %.loc17_16.3: type = type_of_inst %MakeB [template = %.loc17_16.3 (constants.%.a08)]
// CHECK:STDOUT:   %.loc17_16.4: @MakeA.%.loc17_16.3 (%.a08) = splice_inst %MakeB [template = %.loc17_16.4 (constants.%.5c2)]
// CHECK:STDOUT:   %.loc17_23.3: <instruction> = call_action (%.loc17_16.2), false [template]
// CHECK:STDOUT:   %.loc17_23.4: type = type_of_inst %.loc17_23.3 [template = %.loc17_23.4 (constants.%.308)]
// CHECK:STDOUT:   %.loc17_23.5: @MakeA.%.loc17_23.4 (%.308) = splice_inst %.loc17_23.3 [template = %.loc17_23.5 (constants.%.151)]
// CHECK:STDOUT:   %struct_type.field: type = struct_type {.field: @MakeA.%.loc17_23.4 (%.308)} [template = %struct_type.field (constants.%struct_type.field.8e0)]
// CHECK:STDOUT:   %struct: @MakeA.%struct_type.field (%struct_type.field.8e0) = struct_value (%.loc17_23.5) [template = %struct (constants.%struct)]
// CHECK:STDOUT:   %.loc18_4.5: <instruction> = initialize_action %.loc17_23.2, constants.%B, <unexpected>.inst{{[0-9A-F]+}}.loc18_4, constants.%inst.splice_block.426619.1, true [template]
// CHECK:STDOUT:   %.loc18_4.6: %B = splice_inst %.loc18_4.5 [template = %.loc18_4.6 (constants.%.914)]
// CHECK:STDOUT:   %A.val: %A = struct_value (%.loc18_4.6) [template = %A.val (constants.%A.val)]
// CHECK:STDOUT:   %.loc18_4.7: <instruction> = destroy_temporaries_action (%.loc18_4.5, %.loc17_23.3, %MakeB), invalid [template]
// CHECK:STDOUT:   %.loc18_4.8: %empty_tuple.type = splice_inst %.loc18_4.7 [template = %.loc18_4.8 (constants.%.d47)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() -> out %return.param: %A {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %T.ref: type = name_ref T, %T.loc15_20.2 [template = %T.loc15_20.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %.loc17_16.1: type = type_of_inst %MakeB [template = %.loc17_16.3 (constants.%.a08)]
// CHECK:STDOUT:     %.loc17_16.2: @MakeA.%.loc17_16.3 (%.a08) = splice_inst %MakeB [template = %.loc17_16.4 (constants.%.5c2)]
// CHECK:STDOUT:     %.loc17_23.1: type = type_of_inst %.loc17_23.3 [template = %.loc17_23.4 (constants.%.308)]
// CHECK:STDOUT:     %.loc17_23.2: @MakeA.%.loc17_23.4 (%.308) = splice_inst %.loc17_23.3 [template = %.loc17_23.5 (constants.%.151)]
// CHECK:STDOUT:     %.loc18_4.1: @MakeA.%struct_type.field (%struct_type.field.8e0) = struct_literal (%.loc17_23.2) [template = %struct (constants.%struct)]
// CHECK:STDOUT:     %.loc18_4.2: %B = splice_inst %.loc18_4.5 [template = %.loc18_4.6 (constants.%.914)]
// CHECK:STDOUT:     %.loc18_4.3: init %A to %return.param = class_init (%.loc18_4.2) [template = %A.val (constants.%A.val)]
// CHECK:STDOUT:     %.loc18_5: init %A = converted %.loc18_4.1, %.loc18_4.3 [template = %A.val (constants.%A.val)]
// CHECK:STDOUT:     %.loc18_4.4: %empty_tuple.type = splice_inst %.loc18_4.7 [template = %.loc18_4.8 (constants.%.d47)]
// CHECK:STDOUT:     return %.loc18_5 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %MakeA.ref: %MakeA.type = name_ref MakeA, file.%MakeA.decl [concrete = constants.%MakeA]
// CHECK:STDOUT:   %B.ref: type = name_ref B, file.%B.decl [concrete = constants.%B]
// CHECK:STDOUT:   %MakeA.specific_fn: <specific function> = specific_function %MakeA.ref, @MakeA(constants.%B) [concrete = constants.%MakeA.specific_fn]
// CHECK:STDOUT:   %.loc22_10.1: ref %A = temporary_storage
// CHECK:STDOUT:   %MakeA.call: init %A to %.loc22_10.1 = call %MakeA.specific_fn()
// CHECK:STDOUT:   %.loc22_10.2: ref %A = temporary %.loc22_10.1, %MakeA.call
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_10.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_10.2(%self.param: ref %B) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_10.3(%self.param: ref %struct_type.field.8fb) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_10.4(%self.param: ref %A) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @MakeA(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc15_20.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc15_20.1 => constants.%T.d9f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @MakeA(constants.%B) {
// CHECK:STDOUT:   %T.patt.loc15_20.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc15_20.1 => constants.%B
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %MakeB => constants.%inst.name_ref
// CHECK:STDOUT:   %.loc17_16.3 => constants.%B.MakeB.type
// CHECK:STDOUT:   %.loc17_16.4 => constants.%B.MakeB
// CHECK:STDOUT:   %.loc17_23.3 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc17_23.4 => constants.%B
// CHECK:STDOUT:   %.loc17_23.5 => <not constant>
// CHECK:STDOUT:   %struct_type.field => constants.%struct_type.field.8fb
// CHECK:STDOUT:   %struct => <not constant>
// CHECK:STDOUT:   %.loc18_4.5 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc18_4.6 => <not constant>
// CHECK:STDOUT:   %A.val => <not constant>
// CHECK:STDOUT:   %.loc18_4.7 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc18_4.8 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
