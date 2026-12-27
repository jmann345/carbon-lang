// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/initialize_two_specifics.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/initialize_two_specifics.carbon

// --- two_specifics.carbon
library "[[@TEST_NAME]]";

fn Pair[template T: type](x: T) -> (T, T) {
  return (x, x);
}

//@dump-sem-ir-begin
fn Mix[template T: type](x: T) -> ((T, T), i32, (T, T)) {
  return (Pair(x), 0, Pair(x));
}
//@dump-sem-ir-end

alias S = {.a: i32, .b: i32};

//@dump-sem-ir-begin
fn UseInt() -> ((i32, i32), i32, (i32, i32)) {
  return Mix(1 as i32);
}

fn UseStruct(s: S) -> ((S, S), i32, (S, S)) {
  return Mix(s);
}
//@dump-sem-ir-end

// --- fail_convert_in_one_specific.carbon
library "[[@TEST_NAME]]";

fn Pair[template T: type](x: T) -> (T, T) {
  return (x, x);
}

fn Narrow[template T: type](x: T) -> ((i32, i32), (i32, i32)) {
  // CHECK:STDERR:        ╭─┤ fail_convert_in_one_specific.carbon:[[@LINE+26]]:11
  // CHECK:STDERR: ->     │   return (Pair(x), Pair(x));
  // CHECK:STDERR:        ·           ┳━━━━━━
  // CHECK:STDERR:        ·           ┗━━┫ error: cannot implicitly convert expression of type `bool` to
  // CHECK:STDERR:        ·              ┃        `i32`
  // CHECK:STDERR:        ·              ┃        [ConversionFailure]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   return Narrow(true);
  // CHECK:STDERR:        ·          ───┬──
  // CHECK:STDERR:        ·             ╰──┤ in monomorphization of `Narrow(bool)` here
  // CHECK:STDERR:        ·                │ [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_convert_in_one_specific.carbon:[[@LINE+13]]:20
  // CHECK:STDERR: ->     │   return (Pair(x), Pair(x));
  // CHECK:STDERR:        ·                    ┳━━━━━━
  // CHECK:STDERR:        ·                    ┗━━┫ error: cannot implicitly convert expression of type
  // CHECK:STDERR:        ·                       ┃        `bool` to `i32`
  // CHECK:STDERR:        ·                       ┃        [ConversionFailure]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   return Narrow(true);
  // CHECK:STDERR:        ·          ───┬──
  // CHECK:STDERR:        ·             ╰──┤ in monomorphization of `Narrow(bool)` here
  // CHECK:STDERR:        ·                │ [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return (Pair(x), Pair(x));
}

fn UseInt() -> ((i32, i32), (i32, i32)) {
  return Narrow(1 as i32);
}

fn UseBool() -> ((i32, i32), (i32, i32)) {
  return Narrow(true);
}

// --- call_in_argument.carbon
library "[[@TEST_NAME]]";

class Item {
  var a: i32;
  var b: i32;
}
fn Make() -> Item;

class Holder {
  var item: Item;
  var n: i32;
}
fn Take(h: Holder);
fn TakeVar(var h: Holder);

class Number {
  impl as Core.ImplicitAs(i32) {
    fn Convert(self) -> i32;
  }
}

//@dump-sem-ir-begin
// The literal is in the template, but each specific initializes an object of
// its own with the result of `Make()`.
fn Call[template T: type](x: T) {
  Take({.item = Make(), .n = x});
}
//@dump-sem-ir-end

fn CallVar[template T: type](x: T) {
  TakeVar({.n = x, .item = Make()});
}

fn Bind[template T: type](x: T) {
  let h: Holder = {.item = Make(), .n = x};
  Take(h);
}

fn UseInt() {
  Call(1 as i32);
  CallVar(1 as i32);
  Bind(1 as i32);
}

fn UseNumber(n: Number) {
  Call(n);
  CallVar(n);
  Bind(n);
}

// --- conversion_in_literal.carbon
library "[[@TEST_NAME]]";

class Item {
  var a: i32;
  var b: i32;
}
fn Make() -> Item;

class Holder {
  var n: i32;
  var item: Item;
  var last: Item;
}
fn Take(h: Holder);
fn TakeVar(var h: Holder);

impl i32 as Core.As(Item) {
  fn Convert(self) -> Item;
}
impl bool as Core.As(Item) {
  fn Convert(self) -> Item;
}

//@dump-sem-ir-begin
// The temporary that the literal initializes precedes `x as Item`.
fn Convert[template T: type](x: T, n: i32) {
  Take({.item = x as Item, .n = n, .last = Make()});
}
//@dump-sem-ir-end

fn Reordered[template T: type](x: T, n: i32) {
  TakeVar({.last = x as Item, .n = n, .item = Make()});
  let h: Holder = {.n = n, .last = Make(), .item = x as Item};
  Take(h);
}

fn UseInt(n: i32) {
  Convert(1 as i32, n);
  Reordered(1 as i32, n);
}

fn UseBool(n: i32) {
  Convert(true, n);
  Reordered(true, n);
}

// CHECK:STDOUT: --- two_specifics.carbon = $two_specifics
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
// CHECK:STDOUT:   %tuple.type.315: type = tuple_type (type, type) [concrete]
// CHECK:STDOUT:   %tuple.dea: %tuple.type.315 = tuple_value (%T.67db0b.1, %T.67db0b.1) [template]
// CHECK:STDOUT:   %tuple.type.07a: type = tuple_type (%T.67db0b.1, %T.67db0b.1) [template]
// CHECK:STDOUT:   %Pair.type: type = fn_type @Pair [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Pair: %Pair.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.9443dd.1: <witness> = require_complete_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %require_complete.22a: <witness> = require_complete_type %tuple.type.07a [template]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %tuple.type.bf3: type = tuple_type (%tuple.type.315, type, %tuple.type.315) [concrete]
// CHECK:STDOUT:   %tuple.2aa: %tuple.type.bf3 = tuple_value (%tuple.dea, %i32, %tuple.dea) [template]
// CHECK:STDOUT:   %tuple.type.7ca: type = tuple_type (%tuple.type.07a, %i32, %tuple.type.07a) [template]
// CHECK:STDOUT:   %.aeb: Core.Form = init_form %tuple.type.7ca [template]
// CHECK:STDOUT:   %pattern_type.419: type = pattern_type %tuple.type.7ca [template]
// CHECK:STDOUT:   %return.param_patt.1c5: %pattern_type.419 = out_param_pattern [template]
// CHECK:STDOUT:   %return.patt.84f: %pattern_type.419 = return_slot_pattern %return.param_patt.1c5, %tuple.type.7ca [template]
// CHECK:STDOUT:   %Mix.type: type = fn_type @Mix [concrete]
// CHECK:STDOUT:   %Mix: %Mix.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %require_complete.9f5: <witness> = require_complete_type %tuple.type.7ca [template]
// CHECK:STDOUT:   %.a0c7b2.1: type = type_of_inst @Mix.%.loc9_17.3 [template]
// CHECK:STDOUT:   %.33e74b.1: %.a0c7b2.1 = splice_inst @Mix.%.loc9_17.3 [template]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %.a0c7b2.2: type = type_of_inst @Mix.%.loc9_29.3 [template]
// CHECK:STDOUT:   %.33e74b.2: %.a0c7b2.2 = splice_inst @Mix.%.loc9_29.3 [template]
// CHECK:STDOUT:   %tuple.type.904: type = tuple_type (%.a0c7b2.1, Core.IntLiteral, %.a0c7b2.2) [template]
// CHECK:STDOUT:   %tuple.bb8: %tuple.type.904 = tuple_value (%.33e74b.1, %int_0.5c6, %.33e74b.2) [template]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.92e: ref <instruction> = splice_block %tuple.elem0.00f {
// CHECK:STDOUT:       %tuple.elem0.00f: ref @Mix.%tuple.type.loc8_55.1 (%tuple.type.07a) = tuple_access @Mix.%return.param, element0
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.9ce2c2.1: %tuple.type.07a = splice_inst @Mix.%.loc9_30.8 [template]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.c2c: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.2dc, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.c2c) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.c2b: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.8f2: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.c2b, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0a5(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.c23 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.c66, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.79d: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.8b4: ref <instruction> = splice_block %tuple.elem2 {
// CHECK:STDOUT:       %tuple.elem2: ref @Mix.%tuple.type.loc8_55.1 (%tuple.type.07a) = tuple_access @Mix.%return.param, element2
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.9ce2c2.2: %tuple.type.07a = splice_inst @Mix.%.loc9_30.10 [template]
// CHECK:STDOUT:   %tuple.a70: %tuple.type.7ca = tuple_value (%.9ce2c2.1, %int_0.753, %.9ce2c2.2) [template]
// CHECK:STDOUT:   %.6b9: %empty_tuple.type = splice_inst @Mix.%.loc9_30.12 [template]
// CHECK:STDOUT:   %struct_type.a.b: type = struct_type {.a: %i32, .b: %i32} [concrete]
// CHECK:STDOUT:   %tuple.be0: %tuple.type.315 = tuple_value (%i32, %i32) [concrete]
// CHECK:STDOUT:   %tuple.0d7: %tuple.type.bf3 = tuple_value (%tuple.be0, %i32, %tuple.be0) [concrete]
// CHECK:STDOUT:   %tuple.type.35f: type = tuple_type (%i32, %i32) [concrete]
// CHECK:STDOUT:   %tuple.type.5d7: type = tuple_type (%tuple.type.35f, %i32, %tuple.type.35f) [concrete]
// CHECK:STDOUT:   %.eb9: Core.Form = init_form %tuple.type.5d7 [concrete]
// CHECK:STDOUT:   %pattern_type.2eb: type = pattern_type %tuple.type.5d7 [concrete]
// CHECK:STDOUT:   %return.param_patt.3ba: %pattern_type.2eb = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.95f: %pattern_type.2eb = return_slot_pattern %return.param_patt.3ba, %tuple.type.5d7 [concrete]
// CHECK:STDOUT:   %UseInt.type: type = fn_type @UseInt [concrete]
// CHECK:STDOUT:   %UseInt: %UseInt.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %As.type.f78: type = facet_type <@As, @As(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.1b5: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl.ec1(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.8e1: %Core.IntLiteral.as.As.impl.Convert.type.1b5 = struct_value () [symbolic]
// CHECK:STDOUT:   %As.impl_witness.020: <witness> = impl_witness imports.%As.impl_witness_table.e55, @Core.IntLiteral.as.As.impl.ec1(%int_32) [concrete]
// CHECK:STDOUT:   %As.facet: %As.type.f78 = facet_value Core.IntLiteral, (%As.impl_witness.020) [concrete]
// CHECK:STDOUT:   %As.WithSelf.Convert.type.a3a: type = fn_type @As.WithSelf.Convert, @As.WithSelf(%i32, %As.facet) [concrete]
// CHECK:STDOUT:   %.bbe: type = fn_type_with_self_type %As.WithSelf.Convert.type.a3a, %As.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.5e0: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl.ec1(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.b77: %Core.IntLiteral.as.As.impl.Convert.type.5e0 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.As.impl.Convert.b77 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.As.impl.Convert.b77, @Core.IntLiteral.as.As.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.9de: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.As.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %x.param_patt.051: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.0f7: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt.051 [concrete]
// CHECK:STDOUT:   %Mix.specific_fn.8db: <specific function> = specific_function %Mix, @Mix(%i32) [concrete]
// CHECK:STDOUT:   %pattern_type.290: type = pattern_type %struct_type.a.b [concrete]
// CHECK:STDOUT:   %s.param_patt: %pattern_type.290 = value_param_pattern [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.290 = wrapper_binding_pattern s, %s.param_patt [concrete]
// CHECK:STDOUT:   %tuple.86f: %tuple.type.315 = tuple_value (%struct_type.a.b, %struct_type.a.b) [concrete]
// CHECK:STDOUT:   %tuple.ff6: %tuple.type.bf3 = tuple_value (%tuple.86f, %i32, %tuple.86f) [concrete]
// CHECK:STDOUT:   %tuple.type.d2a: type = tuple_type (%struct_type.a.b, %struct_type.a.b) [concrete]
// CHECK:STDOUT:   %tuple.type.f3e: type = tuple_type (%tuple.type.d2a, %i32, %tuple.type.d2a) [concrete]
// CHECK:STDOUT:   %.996: Core.Form = init_form %tuple.type.f3e [concrete]
// CHECK:STDOUT:   %pattern_type.f74: type = pattern_type %tuple.type.f3e [concrete]
// CHECK:STDOUT:   %return.param_patt.10a: %pattern_type.f74 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.4fa: %pattern_type.f74 = return_slot_pattern %return.param_patt.10a, %tuple.type.f3e [concrete]
// CHECK:STDOUT:   %UseStruct.type: type = fn_type @UseStruct [concrete]
// CHECK:STDOUT:   %UseStruct: %UseStruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %x.param_patt.31f: %pattern_type.290 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.b21: %pattern_type.290 = wrapper_binding_pattern x, %x.param_patt.31f [concrete]
// CHECK:STDOUT:   %Mix.specific_fn.b32: <specific function> = specific_function %Mix, @Mix(%struct_type.a.b) [concrete]
// CHECK:STDOUT:   %complete_type.016: <witness> = complete_type_witness %tuple.type.5d7 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.1a0: init %tuple.type.35f = splice_block %Pair.call.4d3 {
// CHECK:STDOUT:       %.41f599.2: %i32 = specific_inst @Mix.%x.ref.loc9_16, @Mix(%i32)
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %.411: ref %tuple.type.35f = splice_block %.e9b {
// CHECK:STDOUT:         %tuple.elem0.00f: ref @Mix.%tuple.type.loc8_55.1 (%tuple.type.07a) = tuple_access @Mix.%return.param, element0
// CHECK:STDOUT:         %.e9b: ref %tuple.type.35f = specific_inst %tuple.elem0.00f, @Mix(%i32)
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %Pair.call.4d3: init %tuple.type.35f to %.411 = call %Pair.specific_fn.41ad9f.3(%.41f599.2)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.732: init %tuple.type.35f = splice_block %Pair.call.d32 {
// CHECK:STDOUT:       %.41f599.1: %i32 = specific_inst @Mix.%x.ref.loc9_28, @Mix(%i32)
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %.bbf: ref %tuple.type.35f = splice_block %.c78 {
// CHECK:STDOUT:         %tuple.elem2: ref @Mix.%tuple.type.loc8_55.1 (%tuple.type.07a) = tuple_access @Mix.%return.param, element2
// CHECK:STDOUT:         %.c78: ref %tuple.type.35f = specific_inst %tuple.elem2, @Mix(%i32)
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %Pair.call.d32: init %tuple.type.35f to %.bbf = call %Pair.specific_fn.41ad9f.2(%.41f599.1)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple.type.fa4: type = tuple_type (%tuple.type.35f, Core.IntLiteral, %tuple.type.35f) [concrete]
// CHECK:STDOUT:   %complete_type.fa7: <witness> = complete_type_witness %tuple.type.35f [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.238: init %tuple.type.35f = splice_block %.1a0 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.df8: init %tuple.type.35f = splice_block %.732 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.9: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type.eb8: <witness> = complete_type_witness %struct_type.a.b [concrete]
// CHECK:STDOUT:   %complete_type.97f: <witness> = complete_type_witness %tuple.type.f3e [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.10: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.174: init %tuple.type.d2a = splice_block %Pair.call.26b {
// CHECK:STDOUT:       %.24dccd.2: %struct_type.a.b = specific_inst @Mix.%x.ref.loc9_16, @Mix(%struct_type.a.b)
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %.87e: ref %tuple.type.d2a = splice_block %.966 {
// CHECK:STDOUT:         %tuple.elem0.00f: ref @Mix.%tuple.type.loc8_55.1 (%tuple.type.07a) = tuple_access @Mix.%return.param, element0
// CHECK:STDOUT:         %.966: ref %tuple.type.d2a = specific_inst %tuple.elem0.00f, @Mix(%struct_type.a.b)
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %Pair.call.26b: init %tuple.type.d2a to %.87e = call %Pair.specific_fn.441cb2.3(%.24dccd.2)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.11: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.793: init %tuple.type.d2a = splice_block %Pair.call.ee3 {
// CHECK:STDOUT:       %.24dccd.1: %struct_type.a.b = specific_inst @Mix.%x.ref.loc9_28, @Mix(%struct_type.a.b)
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %.067: ref %tuple.type.d2a = splice_block %.df1 {
// CHECK:STDOUT:         %tuple.elem2: ref @Mix.%tuple.type.loc8_55.1 (%tuple.type.07a) = tuple_access @Mix.%return.param, element2
// CHECK:STDOUT:         %.df1: ref %tuple.type.d2a = specific_inst %tuple.elem2, @Mix(%struct_type.a.b)
// CHECK:STDOUT:       }
// CHECK:STDOUT:       %Pair.call.ee3: init %tuple.type.d2a to %.067 = call %Pair.specific_fn.441cb2.2(%.24dccd.1)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple.type.84a: type = tuple_type (%tuple.type.d2a, Core.IntLiteral, %tuple.type.d2a) [concrete]
// CHECK:STDOUT:   %complete_type.2b5: <witness> = complete_type_witness %tuple.type.d2a [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.12: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.b6c: init %tuple.type.d2a = splice_block %.174 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.13: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.b5e: init %tuple.type.d2a = splice_block %.793 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.14: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.0a4: @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.846) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0a5.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3dc)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.2dc = impl_witness_table (%Core.import_ref.0a4), @Core.IntLiteral.as.ImplicitAs.impl.0a5 [concrete]
// CHECK:STDOUT:   %Core.import_ref.4bf: @Core.IntLiteral.as.As.impl.ec1.%Core.IntLiteral.as.As.impl.Convert.type (%Core.IntLiteral.as.As.impl.Convert.type.1b5) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.As.impl.ec1.%Core.IntLiteral.as.As.impl.Convert (constants.%Core.IntLiteral.as.As.impl.Convert.8e1)]
// CHECK:STDOUT:   %As.impl_witness_table.e55 = impl_witness_table (%Core.import_ref.4bf), @Core.IntLiteral.as.As.impl.ec1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Mix.decl: %Mix.type = fn_decl @Mix [concrete = constants.%Mix] {
// CHECK:STDOUT:     %T.patt.loc8_18.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc8_18.2 (constants.%T.patt.a4c109.1)]
// CHECK:STDOUT:     %x.param_patt.loc8_27.1: @Mix.%pattern_type.loc8_27 (%pattern_type.51d1c4.1) = value_param_pattern [template = %x.param_patt.loc8_27.2 (constants.%x.param_patt.91d)]
// CHECK:STDOUT:     %x.patt.loc8_27.1: @Mix.%pattern_type.loc8_27 (%pattern_type.51d1c4.1) = wrapper_binding_pattern x, %x.param_patt.loc8_27.1 [template = %x.patt.loc8_27.2 (constants.%x.patt.260)]
// CHECK:STDOUT:     %return.param_patt.loc8_55.1: @Mix.%pattern_type.loc8_55 (%pattern_type.419) = out_param_pattern [template = %return.param_patt.loc8_55.2 (constants.%return.param_patt.1c5)]
// CHECK:STDOUT:     %return.patt.loc8_32.1: @Mix.%pattern_type.loc8_55 (%pattern_type.419) = return_slot_pattern %return.param_patt.loc8_55.1, %.loc8_55.5 [template = %return.patt.loc8_32.2 (constants.%return.patt.84f)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %T.ref.loc8_37: type = name_ref T, %T.loc8_18.2 [template = %T.loc8_18.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %T.ref.loc8_40: type = name_ref T, %T.loc8_18.2 [template = %T.loc8_18.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %.loc8_41: %tuple.type.315 = tuple_literal (%T.ref.loc8_37, %T.ref.loc8_40) [template = %tuple.loc8_41 (constants.%tuple.dea)]
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %T.ref.loc8_50: type = name_ref T, %T.loc8_18.2 [template = %T.loc8_18.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %T.ref.loc8_53: type = name_ref T, %T.loc8_18.2 [template = %T.loc8_18.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %.loc8_54: %tuple.type.315 = tuple_literal (%T.ref.loc8_50, %T.ref.loc8_53) [template = %tuple.loc8_41 (constants.%tuple.dea)]
// CHECK:STDOUT:     %.loc8_55.2: %tuple.type.bf3 = tuple_literal (%.loc8_41, %i32, %.loc8_54) [template = %tuple.loc8_55 (constants.%tuple.2aa)]
// CHECK:STDOUT:     %.loc8_55.3: type = converted constants.%tuple.dea, constants.%tuple.type.07a [template = %tuple.type.loc8_55.1 (constants.%tuple.type.07a)]
// CHECK:STDOUT:     %.loc8_55.4: type = converted constants.%tuple.dea, constants.%tuple.type.07a [template = %tuple.type.loc8_55.1 (constants.%tuple.type.07a)]
// CHECK:STDOUT:     %.loc8_55.5: type = converted %.loc8_55.2, constants.%tuple.type.7ca [template = %tuple.type.loc8_55.2 (constants.%tuple.type.7ca)]
// CHECK:STDOUT:     %.loc8_55.6: Core.Form = init_form %.loc8_55.5 [template = %.loc8_55.1 (constants.%.aeb)]
// CHECK:STDOUT:     %.loc8_20.1: type = splice_block %.loc8_20.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc8_20.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc8_18.2: type = symbolic_binding T, 0, template [template = %T.loc8_18.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %x.param: @Mix.%T.loc8_18.1 (%T.67db0b.1) = value_param call_param0
// CHECK:STDOUT:     %T.ref.loc8_29: type = name_ref T, %T.loc8_18.2 [template = %T.loc8_18.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %x: @Mix.%T.loc8_18.1 (%T.67db0b.1) = wrapper_binding x, %x.param
// CHECK:STDOUT:     %return.param: ref @Mix.%tuple.type.loc8_55.2 (%tuple.type.7ca) = out_param call_param1
// CHECK:STDOUT:     %return: ref @Mix.%tuple.type.loc8_55.2 (%tuple.type.7ca) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %UseInt.decl: %UseInt.type = fn_decl @UseInt [concrete = constants.%UseInt] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.2eb = out_param_pattern [concrete = constants.%return.param_patt.3ba]
// CHECK:STDOUT:     %return.patt: %pattern_type.2eb = return_slot_pattern %return.param_patt, %.loc16_44.5 [concrete = constants.%return.patt.95f]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc16_18: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %i32.loc16_23: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc16_26: %tuple.type.315 = tuple_literal (%i32.loc16_18, %i32.loc16_23) [concrete = constants.%tuple.be0]
// CHECK:STDOUT:     %i32.loc16_29: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %i32.loc16_35: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %i32.loc16_40: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc16_43: %tuple.type.315 = tuple_literal (%i32.loc16_35, %i32.loc16_40) [concrete = constants.%tuple.be0]
// CHECK:STDOUT:     %.loc16_44.2: %tuple.type.bf3 = tuple_literal (%.loc16_26, %i32.loc16_29, %.loc16_43) [concrete = constants.%tuple.0d7]
// CHECK:STDOUT:     %.loc16_44.3: type = converted constants.%tuple.be0, constants.%tuple.type.35f [concrete = constants.%tuple.type.35f]
// CHECK:STDOUT:     %.loc16_44.4: type = converted constants.%tuple.be0, constants.%tuple.type.35f [concrete = constants.%tuple.type.35f]
// CHECK:STDOUT:     %.loc16_44.5: type = converted %.loc16_44.2, constants.%tuple.type.5d7 [concrete = constants.%tuple.type.5d7]
// CHECK:STDOUT:     %.loc16_44.6: Core.Form = init_form %.loc16_44.5 [concrete = constants.%.eb9]
// CHECK:STDOUT:     %return.param: ref %tuple.type.5d7 = out_param call_param0
// CHECK:STDOUT:     %return: ref %tuple.type.5d7 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %UseStruct.decl: %UseStruct.type = fn_decl @UseStruct [concrete = constants.%UseStruct] {
// CHECK:STDOUT:     %s.param_patt: %pattern_type.290 = value_param_pattern [concrete = constants.%s.param_patt]
// CHECK:STDOUT:     %s.patt: %pattern_type.290 = wrapper_binding_pattern s, %s.param_patt [concrete = constants.%s.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.f74 = out_param_pattern [concrete = constants.%return.param_patt.10a]
// CHECK:STDOUT:     %return.patt: %pattern_type.f74 = return_slot_pattern %return.param_patt, %.loc20_43.5 [concrete = constants.%return.patt.4fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %S.ref.loc20_25: type = name_ref S, file.%S [concrete = constants.%struct_type.a.b]
// CHECK:STDOUT:     %S.ref.loc20_28: type = name_ref S, file.%S [concrete = constants.%struct_type.a.b]
// CHECK:STDOUT:     %.loc20_29: %tuple.type.315 = tuple_literal (%S.ref.loc20_25, %S.ref.loc20_28) [concrete = constants.%tuple.86f]
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %S.ref.loc20_38: type = name_ref S, file.%S [concrete = constants.%struct_type.a.b]
// CHECK:STDOUT:     %S.ref.loc20_41: type = name_ref S, file.%S [concrete = constants.%struct_type.a.b]
// CHECK:STDOUT:     %.loc20_42: %tuple.type.315 = tuple_literal (%S.ref.loc20_38, %S.ref.loc20_41) [concrete = constants.%tuple.86f]
// CHECK:STDOUT:     %.loc20_43.2: %tuple.type.bf3 = tuple_literal (%.loc20_29, %i32, %.loc20_42) [concrete = constants.%tuple.ff6]
// CHECK:STDOUT:     %.loc20_43.3: type = converted constants.%tuple.86f, constants.%tuple.type.d2a [concrete = constants.%tuple.type.d2a]
// CHECK:STDOUT:     %.loc20_43.4: type = converted constants.%tuple.86f, constants.%tuple.type.d2a [concrete = constants.%tuple.type.d2a]
// CHECK:STDOUT:     %.loc20_43.5: type = converted %.loc20_43.2, constants.%tuple.type.f3e [concrete = constants.%tuple.type.f3e]
// CHECK:STDOUT:     %.loc20_43.6: Core.Form = init_form %.loc20_43.5 [concrete = constants.%.996]
// CHECK:STDOUT:     %s.param: %struct_type.a.b = value_param call_param0
// CHECK:STDOUT:     %S.ref.loc20_17: type = name_ref S, file.%S [concrete = constants.%struct_type.a.b]
// CHECK:STDOUT:     %s: %struct_type.a.b = wrapper_binding s, %s.param
// CHECK:STDOUT:     %return.param: ref %tuple.type.f3e = out_param call_param1
// CHECK:STDOUT:     %return: ref %tuple.type.f3e = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Mix(%T.loc8_18.2: type) {
// CHECK:STDOUT:   %T.patt.loc8_18.2: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc8_18.2 (constants.%T.patt.a4c109.1)]
// CHECK:STDOUT:   %T.loc8_18.1: type = symbolic_binding T, 0, template [template = %T.loc8_18.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:   %pattern_type.loc8_27: type = pattern_type %T.loc8_18.1 [template = %pattern_type.loc8_27 (constants.%pattern_type.51d1c4.1)]
// CHECK:STDOUT:   %x.param_patt.loc8_27.2: @Mix.%pattern_type.loc8_27 (%pattern_type.51d1c4.1) = value_param_pattern [template = %x.param_patt.loc8_27.2 (constants.%x.param_patt.91d)]
// CHECK:STDOUT:   %x.patt.loc8_27.2: @Mix.%pattern_type.loc8_27 (%pattern_type.51d1c4.1) = wrapper_binding_pattern x, %x.param_patt.loc8_27.2 [template = %x.patt.loc8_27.2 (constants.%x.patt.260)]
// CHECK:STDOUT:   %tuple.loc8_41: %tuple.type.315 = tuple_value (%T.loc8_18.1, %T.loc8_18.1) [template = %tuple.loc8_41 (constants.%tuple.dea)]
// CHECK:STDOUT:   %tuple.loc8_55: %tuple.type.bf3 = tuple_value (%tuple.loc8_41, constants.%i32, %tuple.loc8_41) [template = %tuple.loc8_55 (constants.%tuple.2aa)]
// CHECK:STDOUT:   %tuple.type.loc8_55.1: type = tuple_type (%T.loc8_18.1, %T.loc8_18.1) [template = %tuple.type.loc8_55.1 (constants.%tuple.type.07a)]
// CHECK:STDOUT:   %tuple.type.loc8_55.2: type = tuple_type (%tuple.type.loc8_55.1, constants.%i32, %tuple.type.loc8_55.1) [template = %tuple.type.loc8_55.2 (constants.%tuple.type.7ca)]
// CHECK:STDOUT:   %.loc8_55.1: Core.Form = init_form %tuple.type.loc8_55.2 [template = %.loc8_55.1 (constants.%.aeb)]
// CHECK:STDOUT:   %pattern_type.loc8_55: type = pattern_type %tuple.type.loc8_55.2 [template = %pattern_type.loc8_55 (constants.%pattern_type.419)]
// CHECK:STDOUT:   %return.param_patt.loc8_55.2: @Mix.%pattern_type.loc8_55 (%pattern_type.419) = out_param_pattern [template = %return.param_patt.loc8_55.2 (constants.%return.param_patt.1c5)]
// CHECK:STDOUT:   %return.patt.loc8_32.2: @Mix.%pattern_type.loc8_55 (%pattern_type.419) = return_slot_pattern %return.param_patt.loc8_55.2, %tuple.type.loc8_55.2 [template = %return.patt.loc8_32.2 (constants.%return.patt.84f)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc8_27: <witness> = require_complete_type %T.loc8_18.1 [template = %require_complete.loc8_27 (constants.%require_complete.9443dd.1)]
// CHECK:STDOUT:   %require_complete.loc8_32: <witness> = require_complete_type %tuple.type.loc8_55.2 [template = %require_complete.loc8_32 (constants.%require_complete.9f5)]
// CHECK:STDOUT:   %.loc9_17.3: <instruction> = call_action (%Pair.ref.loc9_11, %x.ref.loc9_16), false [template]
// CHECK:STDOUT:   %.loc9_17.4: type = type_of_inst %.loc9_17.3 [template = %.loc9_17.4 (constants.%.a0c7b2.1)]
// CHECK:STDOUT:   %.loc9_17.5: @Mix.%.loc9_17.4 (%.a0c7b2.1) = splice_inst %.loc9_17.3 [template = %.loc9_17.5 (constants.%.33e74b.1)]
// CHECK:STDOUT:   %.loc9_29.3: <instruction> = call_action (%Pair.ref.loc9_23, %x.ref.loc9_28), false [template]
// CHECK:STDOUT:   %.loc9_29.4: type = type_of_inst %.loc9_29.3 [template = %.loc9_29.4 (constants.%.a0c7b2.2)]
// CHECK:STDOUT:   %.loc9_29.5: @Mix.%.loc9_29.4 (%.a0c7b2.2) = splice_inst %.loc9_29.3 [template = %.loc9_29.5 (constants.%.33e74b.2)]
// CHECK:STDOUT:   %tuple.type.loc9: type = tuple_type (%.loc9_17.4, Core.IntLiteral, %.loc9_29.4) [template = %tuple.type.loc9 (constants.%tuple.type.904)]
// CHECK:STDOUT:   %tuple.loc9_30.1: @Mix.%tuple.type.loc9 (%tuple.type.904) = tuple_value (%.loc9_17.5, constants.%int_0.5c6, %.loc9_29.5) [template = %tuple.loc9_30.1 (constants.%tuple.bb8)]
// CHECK:STDOUT:   %require_complete.loc9: <witness> = require_complete_type %tuple.type.loc8_55.1 [template = %require_complete.loc9 (constants.%require_complete.22a)]
// CHECK:STDOUT:   %.loc9_30.8: <instruction> = initialize_action %.loc9_17.2, %tuple.type.loc8_55.1, <unexpected>.inst{{[0-9A-F]+}}.loc9_30, constants.%inst.splice_block.426619.3, true [template]
// CHECK:STDOUT:   %.loc9_30.9: @Mix.%tuple.type.loc8_55.1 (%tuple.type.07a) = splice_inst %.loc9_30.8 [template = %.loc9_30.9 (constants.%.9ce2c2.1)]
// CHECK:STDOUT:   %.loc9_30.10: <instruction> = initialize_action %.loc9_29.2, %tuple.type.loc8_55.1, <unexpected>.inst{{[0-9A-F]+}}.loc9_30, constants.%inst.splice_block.426619.4, true [template]
// CHECK:STDOUT:   %.loc9_30.11: @Mix.%tuple.type.loc8_55.1 (%tuple.type.07a) = splice_inst %.loc9_30.10 [template = %.loc9_30.11 (constants.%.9ce2c2.2)]
// CHECK:STDOUT:   %tuple.loc9_30.2: @Mix.%tuple.type.loc8_55.2 (%tuple.type.7ca) = tuple_value (%.loc9_30.9, constants.%int_0.753, %.loc9_30.11) [template = %tuple.loc9_30.2 (constants.%tuple.a70)]
// CHECK:STDOUT:   %.loc9_30.12: <instruction> = destroy_temporaries_action (%.loc9_30.10, %.loc9_30.8, %.loc9_29.3, %.loc9_17.3), invalid [template]
// CHECK:STDOUT:   %.loc9_30.13: %empty_tuple.type = splice_inst %.loc9_30.12 [template = %.loc9_30.13 (constants.%.6b9)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @Mix.%T.loc8_18.1 (%T.67db0b.1)) -> out %return.param: @Mix.%tuple.type.loc8_55.2 (%tuple.type.7ca) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %Pair.ref.loc9_11: %Pair.type = name_ref Pair, file.%Pair.decl [concrete = constants.%Pair]
// CHECK:STDOUT:     %x.ref.loc9_16: @Mix.%T.loc8_18.1 (%T.67db0b.1) = name_ref x, %x
// CHECK:STDOUT:     %.loc9_17.1: type = type_of_inst %.loc9_17.3 [template = %.loc9_17.4 (constants.%.a0c7b2.1)]
// CHECK:STDOUT:     %.loc9_17.2: @Mix.%.loc9_17.4 (%.a0c7b2.1) = splice_inst %.loc9_17.3 [template = %.loc9_17.5 (constants.%.33e74b.1)]
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %Pair.ref.loc9_23: %Pair.type = name_ref Pair, file.%Pair.decl [concrete = constants.%Pair]
// CHECK:STDOUT:     %x.ref.loc9_28: @Mix.%T.loc8_18.1 (%T.67db0b.1) = name_ref x, %x
// CHECK:STDOUT:     %.loc9_29.1: type = type_of_inst %.loc9_29.3 [template = %.loc9_29.4 (constants.%.a0c7b2.2)]
// CHECK:STDOUT:     %.loc9_29.2: @Mix.%.loc9_29.4 (%.a0c7b2.2) = splice_inst %.loc9_29.3 [template = %.loc9_29.5 (constants.%.33e74b.2)]
// CHECK:STDOUT:     %.loc9_30.1: @Mix.%tuple.type.loc9 (%tuple.type.904) = tuple_literal (%.loc9_17.2, %int_0, %.loc9_29.2) [template = %tuple.loc9_30.1 (constants.%tuple.bb8)]
// CHECK:STDOUT:     %.loc9_30.2: @Mix.%tuple.type.loc8_55.1 (%tuple.type.07a) = splice_inst %.loc9_30.8 [template = %.loc9_30.9 (constants.%.9ce2c2.1)]
// CHECK:STDOUT:     %impl.elem0: %.8f2 = impl_witness_access constants.%ImplicitAs.impl_witness.c2c, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c66]
// CHECK:STDOUT:     %bound_method.loc9_30.1: <bound method> = bound_method %int_0, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:     %bound_method.loc9_30.2: <bound method> = bound_method %int_0, %specific_fn [concrete = constants.%bound_method.79d]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc9_30.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:     %.loc9_30.3: init %i32 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.753]
// CHECK:STDOUT:     %tuple.elem1: ref %i32 = tuple_access %return.param, element1
// CHECK:STDOUT:     %.loc9_30.4: init %i32 to %tuple.elem1 = in_place_init %.loc9_30.3 [concrete = constants.%int_0.753]
// CHECK:STDOUT:     %.loc9_30.5: @Mix.%tuple.type.loc8_55.1 (%tuple.type.07a) = splice_inst %.loc9_30.10 [template = %.loc9_30.11 (constants.%.9ce2c2.2)]
// CHECK:STDOUT:     %.loc9_30.6: init @Mix.%tuple.type.loc8_55.2 (%tuple.type.7ca) to %return.param = tuple_init (%.loc9_30.2, %.loc9_30.4, %.loc9_30.5) [template = %tuple.loc9_30.2 (constants.%tuple.a70)]
// CHECK:STDOUT:     %.loc9_31: init @Mix.%tuple.type.loc8_55.2 (%tuple.type.7ca) = converted %.loc9_30.1, %.loc9_30.6 [template = %tuple.loc9_30.2 (constants.%tuple.a70)]
// CHECK:STDOUT:     %.loc9_30.7: %empty_tuple.type = splice_inst %.loc9_30.12 [template = %.loc9_30.13 (constants.%.6b9)]
// CHECK:STDOUT:     return %.loc9_31 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_30.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_30.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @UseInt() -> out %return.param: %tuple.type.5d7 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Mix.ref: %Mix.type = name_ref Mix, file.%Mix.decl [concrete = constants.%Mix]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %i32.loc17: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %impl.elem0: %.bbe = impl_witness_access constants.%As.impl_witness.020, element0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.b77]
// CHECK:STDOUT:   %bound_method.loc17_16.1: <bound method> = bound_method %int_1, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.As.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc17_16.2: <bound method> = bound_method %int_1, %specific_fn [concrete = constants.%bound_method.9de]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.call: init %i32 = call %bound_method.loc17_16.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc17_16.1: %i32 = value_of_initializer %Core.IntLiteral.as.As.impl.Convert.call [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc17_16.2: %i32 = converted %int_1, %.loc17_16.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Mix.specific_fn: <specific function> = specific_function %Mix.ref, @Mix(constants.%i32) [concrete = constants.%Mix.specific_fn.8db]
// CHECK:STDOUT:   %.loc16_44.1: ref %tuple.type.5d7 = splice_block %return.param {}
// CHECK:STDOUT:   %Mix.call: init %tuple.type.5d7 to %.loc16_44.1 = call %Mix.specific_fn(%.loc17_16.2)
// CHECK:STDOUT:   return %Mix.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @UseStruct(%s.param: %struct_type.a.b) -> out %return.param: %tuple.type.f3e {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Mix.ref: %Mix.type = name_ref Mix, file.%Mix.decl [concrete = constants.%Mix]
// CHECK:STDOUT:   %s.ref: %struct_type.a.b = name_ref s, %s
// CHECK:STDOUT:   %Mix.specific_fn: <specific function> = specific_function %Mix.ref, @Mix(constants.%struct_type.a.b) [concrete = constants.%Mix.specific_fn.b32]
// CHECK:STDOUT:   %.loc20_43.1: ref %tuple.type.f3e = splice_block %return.param {}
// CHECK:STDOUT:   %Mix.call: init %tuple.type.f3e to %.loc20_43.1 = call %Mix.specific_fn(%s.ref)
// CHECK:STDOUT:   return %Mix.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Mix(constants.%T.67db0b.1) {
// CHECK:STDOUT:   %T.patt.loc8_18.2 => constants.%T.patt.a4c109.1
// CHECK:STDOUT:   %T.loc8_18.1 => constants.%T.67db0b.1
// CHECK:STDOUT:   %pattern_type.loc8_27 => constants.%pattern_type.51d1c4.1
// CHECK:STDOUT:   %x.param_patt.loc8_27.2 => constants.%x.param_patt.91d
// CHECK:STDOUT:   %x.patt.loc8_27.2 => constants.%x.patt.260
// CHECK:STDOUT:   %tuple.loc8_41 => constants.%tuple.dea
// CHECK:STDOUT:   %tuple.loc8_55 => constants.%tuple.2aa
// CHECK:STDOUT:   %tuple.type.loc8_55.1 => constants.%tuple.type.07a
// CHECK:STDOUT:   %tuple.type.loc8_55.2 => constants.%tuple.type.7ca
// CHECK:STDOUT:   %.loc8_55.1 => constants.%.aeb
// CHECK:STDOUT:   %pattern_type.loc8_55 => constants.%pattern_type.419
// CHECK:STDOUT:   %return.param_patt.loc8_55.2 => constants.%return.param_patt.1c5
// CHECK:STDOUT:   %return.patt.loc8_32.2 => constants.%return.patt.84f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Mix(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc8_18.2 => constants.%T.patt.a4c109.1
// CHECK:STDOUT:   %T.loc8_18.1 => constants.%i32
// CHECK:STDOUT:   %pattern_type.loc8_27 => constants.%pattern_type.d94
// CHECK:STDOUT:   %x.param_patt.loc8_27.2 => constants.%x.param_patt.051
// CHECK:STDOUT:   %x.patt.loc8_27.2 => constants.%x.patt.0f7
// CHECK:STDOUT:   %tuple.loc8_41 => constants.%tuple.be0
// CHECK:STDOUT:   %tuple.loc8_55 => constants.%tuple.0d7
// CHECK:STDOUT:   %tuple.type.loc8_55.1 => constants.%tuple.type.35f
// CHECK:STDOUT:   %tuple.type.loc8_55.2 => constants.%tuple.type.5d7
// CHECK:STDOUT:   %.loc8_55.1 => constants.%.eb9
// CHECK:STDOUT:   %pattern_type.loc8_55 => constants.%pattern_type.2eb
// CHECK:STDOUT:   %return.param_patt.loc8_55.2 => constants.%return.param_patt.3ba
// CHECK:STDOUT:   %return.patt.loc8_32.2 => constants.%return.patt.95f
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc8_27 => constants.%complete_type.f8a
// CHECK:STDOUT:   %require_complete.loc8_32 => constants.%complete_type.016
// CHECK:STDOUT:   %.loc9_17.3 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc9_17.4 => constants.%tuple.type.35f
// CHECK:STDOUT:   %.loc9_17.5 => <not constant>
// CHECK:STDOUT:   %.loc9_29.3 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc9_29.4 => constants.%tuple.type.35f
// CHECK:STDOUT:   %.loc9_29.5 => <not constant>
// CHECK:STDOUT:   %tuple.type.loc9 => constants.%tuple.type.fa4
// CHECK:STDOUT:   %tuple.loc9_30.1 => <not constant>
// CHECK:STDOUT:   %require_complete.loc9 => constants.%complete_type.fa7
// CHECK:STDOUT:   %.loc9_30.8 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc9_30.9 => <not constant>
// CHECK:STDOUT:   %.loc9_30.10 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc9_30.11 => <not constant>
// CHECK:STDOUT:   %tuple.loc9_30.2 => <not constant>
// CHECK:STDOUT:   %.loc9_30.12 => constants.%inst.splice_block.426619.9
// CHECK:STDOUT:   %.loc9_30.13 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Mix(constants.%struct_type.a.b) {
// CHECK:STDOUT:   %T.patt.loc8_18.2 => constants.%T.patt.a4c109.1
// CHECK:STDOUT:   %T.loc8_18.1 => constants.%struct_type.a.b
// CHECK:STDOUT:   %pattern_type.loc8_27 => constants.%pattern_type.290
// CHECK:STDOUT:   %x.param_patt.loc8_27.2 => constants.%x.param_patt.31f
// CHECK:STDOUT:   %x.patt.loc8_27.2 => constants.%x.patt.b21
// CHECK:STDOUT:   %tuple.loc8_41 => constants.%tuple.86f
// CHECK:STDOUT:   %tuple.loc8_55 => constants.%tuple.ff6
// CHECK:STDOUT:   %tuple.type.loc8_55.1 => constants.%tuple.type.d2a
// CHECK:STDOUT:   %tuple.type.loc8_55.2 => constants.%tuple.type.f3e
// CHECK:STDOUT:   %.loc8_55.1 => constants.%.996
// CHECK:STDOUT:   %pattern_type.loc8_55 => constants.%pattern_type.f74
// CHECK:STDOUT:   %return.param_patt.loc8_55.2 => constants.%return.param_patt.10a
// CHECK:STDOUT:   %return.patt.loc8_32.2 => constants.%return.patt.4fa
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc8_27 => constants.%complete_type.eb8
// CHECK:STDOUT:   %require_complete.loc8_32 => constants.%complete_type.97f
// CHECK:STDOUT:   %.loc9_17.3 => constants.%inst.splice_block.426619.10
// CHECK:STDOUT:   %.loc9_17.4 => constants.%tuple.type.d2a
// CHECK:STDOUT:   %.loc9_17.5 => <not constant>
// CHECK:STDOUT:   %.loc9_29.3 => constants.%inst.splice_block.426619.11
// CHECK:STDOUT:   %.loc9_29.4 => constants.%tuple.type.d2a
// CHECK:STDOUT:   %.loc9_29.5 => <not constant>
// CHECK:STDOUT:   %tuple.type.loc9 => constants.%tuple.type.84a
// CHECK:STDOUT:   %tuple.loc9_30.1 => <not constant>
// CHECK:STDOUT:   %require_complete.loc9 => constants.%complete_type.2b5
// CHECK:STDOUT:   %.loc9_30.8 => constants.%inst.splice_block.426619.12
// CHECK:STDOUT:   %.loc9_30.9 => <not constant>
// CHECK:STDOUT:   %.loc9_30.10 => constants.%inst.splice_block.426619.13
// CHECK:STDOUT:   %.loc9_30.11 => <not constant>
// CHECK:STDOUT:   %tuple.loc9_30.2 => <not constant>
// CHECK:STDOUT:   %.loc9_30.12 => constants.%inst.splice_block.426619.14
// CHECK:STDOUT:   %.loc9_30.13 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- call_in_argument.carbon = $call_in_argument
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Item: type = class_type @Item [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %struct_type.a.b: type = struct_type {.a: %i32, .b: %i32} [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %Holder: type = class_type @Holder [concrete]
// CHECK:STDOUT:   %struct_type.item.n.ace: type = struct_type {.item: %Item, .n: %i32} [concrete]
// CHECK:STDOUT:   %Take.type: type = fn_type @Take [concrete]
// CHECK:STDOUT:   %Take: %Take.type = struct_value () [concrete]
// CHECK:STDOUT:   %Number: type = class_type @Number [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.0e9: <witness> = impl_witness @Number.as.ImplicitAs.impl.%ImplicitAs.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.b84: type = pattern_type %Number [concrete]
// CHECK:STDOUT:   %Number.as.ImplicitAs.impl.Convert.type: type = fn_type @Number.as.ImplicitAs.impl.Convert [concrete]
// CHECK:STDOUT:   %Number.as.ImplicitAs.impl.Convert: %Number.as.ImplicitAs.impl.Convert.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value %Number, (%ImplicitAs.impl_witness.0e9) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.e7d: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %complete_type.357: <witness> = complete_type_witness %empty_struct_type [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %T.patt.a4c109.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67db0b.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d1c4.2: type = pattern_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %x.param_patt.91d: %pattern_type.51d1c4.2 = value_param_pattern [template]
// CHECK:STDOUT:   %x.patt.260: %pattern_type.51d1c4.2 = wrapper_binding_pattern x, %x.param_patt.91d [template]
// CHECK:STDOUT:   %Call.type: type = fn_type @Call [concrete]
// CHECK:STDOUT:   %Call: %Call.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.9443dd.1: <witness> = require_complete_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %struct_type.item.n.91c: type = struct_type {.item: %Item, .n: %T.67db0b.1} [template]
// CHECK:STDOUT:   %.d19: type = type_of_inst @Call.%.loc26_32.5 [template]
// CHECK:STDOUT:   %.b1d: %.d19 = splice_inst @Call.%.loc26_32.5 [template]
// CHECK:STDOUT:   %require_complete.aab: <witness> = require_complete_type %.d19 [template]
// CHECK:STDOUT:   %.b33: %.d19 = splice_inst @Call.%.loc26_32.8 [template]
// CHECK:STDOUT:   %.f3f3: %empty_tuple.type = splice_inst @Call.%.loc26_32.10 [template]
// CHECK:STDOUT:   %x.param_patt.051: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.0f7: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt.051 [concrete]
// CHECK:STDOUT:   %x.param_patt.24c: %pattern_type.b84 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.90d: %pattern_type.b84 = wrapper_binding_pattern x, %x.param_patt.24c [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f9acf7.1: ref %Item = splice_block %.642b51.4 {
// CHECK:STDOUT:       %.7b2266.4: ref %Holder = temporary_storage
// CHECK:STDOUT:       %.642b51.4: ref %Item = class_element_access %.7b2266.4, element0
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.b1b: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c66: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.b1b) [concrete]
// CHECK:STDOUT:   %.0fb: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c66, %Copy.facet.b1b [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.1ce: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.ec0: %Int.as.Copy.impl.Op.type.1ce = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.ec0, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.469: init %empty_tuple.type = splice_block %Take.call.a2e {
// CHECK:STDOUT:       %.28b: %struct_type.item.n.ace = specific_inst @Call.%.loc26_31, @Call(%i32)
// CHECK:STDOUT:       %.5c2: %i32 = specific_inst @Call.%x.ref, @Call(%i32)
// CHECK:STDOUT:       %impl.elem0.6a3b4f.3: %.0fb = impl_witness_access %Copy.impl_witness.a09, element0 [concrete = %Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:       %bound_method.269: <bound method> = bound_method %.5c2, %impl.elem0.6a3b4f.3
// CHECK:STDOUT:       %specific_fn.21e6e2.3: <specific function> = specific_function %impl.elem0.6a3b4f.3, @Int.as.Copy.impl.Op(%int_32) [concrete = %Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:       %bound_method.ea8: <bound method> = bound_method %.5c2, %specific_fn.21e6e2.3
// CHECK:STDOUT:       %Int.as.Copy.impl.Op.call.4ce: init %i32 = call %bound_method.ea8(%.5c2)
// CHECK:STDOUT:       %.6223a8.4: ref %i32 = class_element_access %.7b2266.4, element1
// CHECK:STDOUT:       %.4ad: init %i32 to %.6223a8.4 = in_place_init %Int.as.Copy.impl.Op.call.4ce
// CHECK:STDOUT:       %.f7e: init %Holder to %.7b2266.4 = class_init (@Call.%Make.call, %.4ad)
// CHECK:STDOUT:       %.fb3: init %Holder = converted %.28b, %.f7e
// CHECK:STDOUT:       %.2a4: ref %Holder = temporary %.7b2266.4, %.fb3
// CHECK:STDOUT:       %.7e8: %Holder = acquire_value %.2a4
// CHECK:STDOUT:       %Take.call.a2e: init %empty_tuple.type = call %Take(%.7e8)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type.782: <witness> = complete_type_witness %empty_tuple.type [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.23f: init %empty_tuple.type = splice_block %.469 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %struct_type.item.n.b04: type = struct_type {.item: %Item, .n: %Number} [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.12: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f9acf7.3: ref %Item = splice_block %.642b51.2 {
// CHECK:STDOUT:       %.7b2266.2: ref %Holder = temporary_storage
// CHECK:STDOUT:       %.642b51.2: ref %Item = class_element_access %.7b2266.2, element0
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.086: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.e7d, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.13: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.1b7: init %empty_tuple.type = splice_block %Take.call.e56 {
// CHECK:STDOUT:       %.bef: %struct_type.item.n.b04 = specific_inst @Call.%.loc26_31, @Call(%Number)
// CHECK:STDOUT:       %.a41: %Number = specific_inst @Call.%x.ref, @Call(%Number)
// CHECK:STDOUT:       %impl.elem0.974f0e.3: %.086 = impl_witness_access %ImplicitAs.impl_witness.0e9, element0 [concrete = %Number.as.ImplicitAs.impl.Convert]
// CHECK:STDOUT:       %bound_method.848: <bound method> = bound_method %.a41, %impl.elem0.974f0e.3
// CHECK:STDOUT:       %Number.as.ImplicitAs.impl.Convert.call.2a2: init %i32 = call %bound_method.848(%.a41)
// CHECK:STDOUT:       %.925: init %i32 = converted %.a41, %Number.as.ImplicitAs.impl.Convert.call.2a2
// CHECK:STDOUT:       %.6223a8.2: ref %i32 = class_element_access %.7b2266.2, element1
// CHECK:STDOUT:       %.384: init %i32 to %.6223a8.2 = in_place_init %.925
// CHECK:STDOUT:       %.938: init %Holder to %.7b2266.2 = class_init (@Call.%Make.call, %.384)
// CHECK:STDOUT:       %.27d: init %Holder = converted %.bef, %.938
// CHECK:STDOUT:       %.456: ref %Holder = temporary %.7b2266.2, %.27d
// CHECK:STDOUT:       %.d09: %Holder = acquire_value %.456
// CHECK:STDOUT:       %Take.call.e56: init %empty_tuple.type = call %Take(%.d09)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.14: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.40e: init %empty_tuple.type = splice_block %.1b7 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.15: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.4: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Call.decl: %Call.type = fn_decl @Call [concrete = constants.%Call] {
// CHECK:STDOUT:     %T.patt.loc25_19.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc25_19.2 (constants.%T.patt.a4c109.1)]
// CHECK:STDOUT:     %x.param_patt.loc25_28.1: @Call.%pattern_type (%pattern_type.51d1c4.2) = value_param_pattern [template = %x.param_patt.loc25_28.2 (constants.%x.param_patt.91d)]
// CHECK:STDOUT:     %x.patt.loc25_28.1: @Call.%pattern_type (%pattern_type.51d1c4.2) = wrapper_binding_pattern x, %x.param_patt.loc25_28.1 [template = %x.patt.loc25_28.2 (constants.%x.patt.260)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc25_21.1: type = splice_block %.loc25_21.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc25_21.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc25_19.2: type = symbolic_binding T, 0, template [template = %T.loc25_19.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %x.param: @Call.%T.loc25_19.1 (%T.67db0b.1) = value_param call_param0
// CHECK:STDOUT:     %T.ref: type = name_ref T, %T.loc25_19.2 [template = %T.loc25_19.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %x: @Call.%T.loc25_19.1 (%T.67db0b.1) = wrapper_binding x, %x.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Call(%T.loc25_19.2: type) {
// CHECK:STDOUT:   %T.patt.loc25_19.2: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc25_19.2 (constants.%T.patt.a4c109.1)]
// CHECK:STDOUT:   %T.loc25_19.1: type = symbolic_binding T, 0, template [template = %T.loc25_19.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc25_19.1 [template = %pattern_type (constants.%pattern_type.51d1c4.2)]
// CHECK:STDOUT:   %x.param_patt.loc25_28.2: @Call.%pattern_type (%pattern_type.51d1c4.2) = value_param_pattern [template = %x.param_patt.loc25_28.2 (constants.%x.param_patt.91d)]
// CHECK:STDOUT:   %x.patt.loc25_28.2: @Call.%pattern_type (%pattern_type.51d1c4.2) = wrapper_binding_pattern x, %x.param_patt.loc25_28.2 [template = %x.patt.loc25_28.2 (constants.%x.patt.260)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc25: <witness> = require_complete_type %T.loc25_19.1 [template = %require_complete.loc25 (constants.%require_complete.9443dd.1)]
// CHECK:STDOUT:   %struct_type.item.n: type = struct_type {.item: %Item, .n: @Call.%T.loc25_19.1 (%T.67db0b.1)} [template = %struct_type.item.n (constants.%struct_type.item.n.91c)]
// CHECK:STDOUT:   %.loc26_22.2: <instruction> = temporary_storage_action constants.%Item [template]
// CHECK:STDOUT:   %.loc26_32.5: <instruction> = call_action (%Take.ref, %.loc26_31), false [template]
// CHECK:STDOUT:   %.loc26_32.6: type = type_of_inst %.loc26_32.5 [template = %.loc26_32.6 (constants.%.d19)]
// CHECK:STDOUT:   %.loc26_32.7: @Call.%.loc26_32.6 (%.d19) = splice_inst %.loc26_32.5 [template = %.loc26_32.7 (constants.%.b1d)]
// CHECK:STDOUT:   %require_complete.loc26: <witness> = require_complete_type %.loc26_32.6 [template = %require_complete.loc26 (constants.%require_complete.aab)]
// CHECK:STDOUT:   %.loc26_32.8: <instruction> = convert_to_category_action %.loc26_32.2, discarded [template]
// CHECK:STDOUT:   %.loc26_32.9: @Call.%.loc26_32.6 (%.d19) = splice_inst %.loc26_32.8 [template = %.loc26_32.9 (constants.%.b33)]
// CHECK:STDOUT:   %.loc26_32.10: <instruction> = destroy_temporaries_action (%.loc26_32.8, %.loc26_32.5), invalid [template]
// CHECK:STDOUT:   %.loc26_32.11: %empty_tuple.type = splice_inst %.loc26_32.10 [template = %.loc26_32.11 (constants.%.f3f3)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @Call.%T.loc25_19.1 (%T.67db0b.1)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %Take.ref: %Take.type = name_ref Take, file.%Take.decl [concrete = constants.%Take]
// CHECK:STDOUT:     %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:     %.loc26_22.1: ref %Item = splice_inst %.loc26_22.2
// CHECK:STDOUT:     %Make.call: init %Item to %.loc26_22.1 = call %Make.ref()
// CHECK:STDOUT:     %x.ref: @Call.%T.loc25_19.1 (%T.67db0b.1) = name_ref x, %x
// CHECK:STDOUT:     %.loc26_31: @Call.%struct_type.item.n (%struct_type.item.n.91c) = struct_literal (%Make.call, %x.ref)
// CHECK:STDOUT:     %.loc26_32.1: type = type_of_inst %.loc26_32.5 [template = %.loc26_32.6 (constants.%.d19)]
// CHECK:STDOUT:     %.loc26_32.2: @Call.%.loc26_32.6 (%.d19) = splice_inst %.loc26_32.5 [template = %.loc26_32.7 (constants.%.b1d)]
// CHECK:STDOUT:     %.loc26_32.3: @Call.%.loc26_32.6 (%.d19) = splice_inst %.loc26_32.8 [template = %.loc26_32.9 (constants.%.b33)]
// CHECK:STDOUT:     %.loc26_32.4: %empty_tuple.type = splice_inst %.loc26_32.10 [template = %.loc26_32.11 (constants.%.f3f3)]
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc26_31.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc26_31.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc26_31.3(%self.param: ref %struct_type.a.b) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc26_31.4(%self.param: ref %Item) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc26_31.5(%self.param: ref %struct_type.item.n.ace) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc26_31.6(%self.param: ref %Holder) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Call(constants.%T.67db0b.1) {
// CHECK:STDOUT:   %T.patt.loc25_19.2 => constants.%T.patt.a4c109.1
// CHECK:STDOUT:   %T.loc25_19.1 => constants.%T.67db0b.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d1c4.2
// CHECK:STDOUT:   %x.param_patt.loc25_28.2 => constants.%x.param_patt.91d
// CHECK:STDOUT:   %x.patt.loc25_28.2 => constants.%x.patt.260
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Call(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc25_19.2 => constants.%T.patt.a4c109.1
// CHECK:STDOUT:   %T.loc25_19.1 => constants.%i32
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %x.param_patt.loc25_28.2 => constants.%x.param_patt.051
// CHECK:STDOUT:   %x.patt.loc25_28.2 => constants.%x.patt.0f7
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc25 => constants.%complete_type.f8a
// CHECK:STDOUT:   %struct_type.item.n => constants.%struct_type.item.n.ace
// CHECK:STDOUT:   %.loc26_22.2 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc26_32.5 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc26_32.6 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc26_32.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc26 => constants.%complete_type.782
// CHECK:STDOUT:   %.loc26_32.8 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc26_32.9 => <not constant>
// CHECK:STDOUT:   %.loc26_32.10 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc26_32.11 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Call(constants.%Number) {
// CHECK:STDOUT:   %T.patt.loc25_19.2 => constants.%T.patt.a4c109.1
// CHECK:STDOUT:   %T.loc25_19.1 => constants.%Number
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.b84
// CHECK:STDOUT:   %x.param_patt.loc25_28.2 => constants.%x.param_patt.24c
// CHECK:STDOUT:   %x.patt.loc25_28.2 => constants.%x.patt.90d
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc25 => constants.%complete_type.357
// CHECK:STDOUT:   %struct_type.item.n => constants.%struct_type.item.n.b04
// CHECK:STDOUT:   %.loc26_22.2 => constants.%inst.splice_block.426619.12
// CHECK:STDOUT:   %.loc26_32.5 => constants.%inst.splice_block.426619.13
// CHECK:STDOUT:   %.loc26_32.6 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc26_32.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc26 => constants.%complete_type.782
// CHECK:STDOUT:   %.loc26_32.8 => constants.%inst.splice_block.426619.14
// CHECK:STDOUT:   %.loc26_32.9 => <not constant>
// CHECK:STDOUT:   %.loc26_32.10 => constants.%inst.splice_block.426619.15
// CHECK:STDOUT:   %.loc26_32.11 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- conversion_in_literal.carbon = $conversion_in_literal
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Item: type = class_type @Item [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %struct_type.a.b: type = struct_type {.a: %i32, .b: %i32} [concrete]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %Holder: type = class_type @Holder [concrete]
// CHECK:STDOUT:   %struct_type.n.item.last.ccd: type = struct_type {.n: %i32, .item: %Item, .last: %Item} [concrete]
// CHECK:STDOUT:   %Take.type: type = fn_type @Take [concrete]
// CHECK:STDOUT:   %Take: %Take.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %As.type.320: type = facet_type <@As, @As(%Item)> [concrete]
// CHECK:STDOUT:   %As.impl_witness.ce9: <witness> = impl_witness @i32.as.As.impl.%As.impl_witness_table [concrete]
// CHECK:STDOUT:   %i32.as.As.impl.Convert.type: type = fn_type @i32.as.As.impl.Convert [concrete]
// CHECK:STDOUT:   %i32.as.As.impl.Convert: %i32.as.As.impl.Convert.type = struct_value () [concrete]
// CHECK:STDOUT:   %As.facet.1e6: %As.type.320 = facet_value %i32, (%As.impl_witness.ce9) [concrete]
// CHECK:STDOUT:   %As.WithSelf.Convert.type.ae7: type = fn_type @As.WithSelf.Convert, @As.WithSelf(%Item, %As.facet.1e6) [concrete]
// CHECK:STDOUT:   %As.impl_witness.c94: <witness> = impl_witness @bool.as.As.impl.%As.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %bool.as.As.impl.Convert.type: type = fn_type @bool.as.As.impl.Convert [concrete]
// CHECK:STDOUT:   %bool.as.As.impl.Convert: %bool.as.As.impl.Convert.type = struct_value () [concrete]
// CHECK:STDOUT:   %As.facet.be2: %As.type.320 = facet_value bool, (%As.impl_witness.c94) [concrete]
// CHECK:STDOUT:   %As.WithSelf.Convert.type.1b1: type = fn_type @As.WithSelf.Convert, @As.WithSelf(%Item, %As.facet.be2) [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %T.patt.a4c109.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67db0b.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d1c4.2: type = pattern_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %x.param_patt.91d: %pattern_type.51d1c4.2 = value_param_pattern [template]
// CHECK:STDOUT:   %x.patt.260: %pattern_type.51d1c4.2 = wrapper_binding_pattern x, %x.param_patt.91d [template]
// CHECK:STDOUT:   %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete]
// CHECK:STDOUT:   %Convert.type: type = fn_type @Convert [concrete]
// CHECK:STDOUT:   %Convert: %Convert.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.9443dd.1: <witness> = require_complete_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %.1066f5.1: %Item = splice_inst @Convert.%.loc27_19.3 [template]
// CHECK:STDOUT:   %struct_type.item.n.last.168: type = struct_type {.item: %Item, .n: %i32, .last: %Item} [concrete]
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
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.7335e7.1: ref <instruction> = splice_block %.aa5aec.6 {
// CHECK:STDOUT:       %.aa5aec.6: ref %Item = class_element_access @Convert.%.loc27_50.11, element1
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.51ea51.1: %Item = splice_inst @Convert.%.loc27_50.12 [template]
// CHECK:STDOUT:   %.7acf08.1: %empty_tuple.type = splice_inst @Convert.%.loc27_50.14 [template]
// CHECK:STDOUT:   %x.param_patt.051: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.0f7: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt.051 [concrete]
// CHECK:STDOUT:   %x.param_patt.37d: %pattern_type.831 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.e47: %pattern_type.831 = wrapper_binding_pattern x, %x.param_patt.37d [concrete]
// CHECK:STDOUT:   %.932: type = fn_type_with_self_type %As.WithSelf.Convert.type.ae7, %As.facet.1e6 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.1f1: init %Item = splice_block %i32.as.As.impl.Convert.call.c1d {
// CHECK:STDOUT:       %.77d: %i32 = specific_inst @Convert.%x.ref, @Convert(%i32)
// CHECK:STDOUT:       %impl.elem0.86a9d2.3: %.932 = impl_witness_access %As.impl_witness.ce9, element0 [concrete = %i32.as.As.impl.Convert]
// CHECK:STDOUT:       %bound_method.e28: <bound method> = bound_method %.77d, %impl.elem0.86a9d2.3
// CHECK:STDOUT:       %.aa5aec.4: ref %Item = class_element_access @Convert.%.loc27_50.11, element1
// CHECK:STDOUT:       %i32.as.As.impl.Convert.call.c1d: init %Item to %.aa5aec.4 = call %bound_method.e28(%.77d)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.c56: init %Item = splice_block %.1f1 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %complete_type.127: <witness> = complete_type_witness bool [concrete]
// CHECK:STDOUT:   %.08f: type = fn_type_with_self_type %As.WithSelf.Convert.type.1b1, %As.facet.be2 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.13: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.246: init %Item = splice_block %bool.as.As.impl.Convert.call.875 {
// CHECK:STDOUT:       %.134: bool = specific_inst @Convert.%x.ref, @Convert(bool)
// CHECK:STDOUT:       %impl.elem0.ae3376.3: %.08f = impl_witness_access %As.impl_witness.c94, element0 [concrete = %bool.as.As.impl.Convert]
// CHECK:STDOUT:       %bound_method.e6c: <bound method> = bound_method %.134, %impl.elem0.ae3376.3
// CHECK:STDOUT:       %.aa5aec.2: ref %Item = class_element_access @Convert.%.loc27_50.11, element1
// CHECK:STDOUT:       %bool.as.As.impl.Convert.call.875: init %Item to %.aa5aec.2 = call %bound_method.e6c(%.134)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.14: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.718: init %Item = splice_block %.246 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.15: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.4: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Convert.decl: %Convert.type = fn_decl @Convert [concrete = constants.%Convert] {
// CHECK:STDOUT:     %T.patt.loc26_22.1: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc26_22.2 (constants.%T.patt.a4c109.1)]
// CHECK:STDOUT:     %x.param_patt.loc26_31.1: @Convert.%pattern_type (%pattern_type.51d1c4.2) = value_param_pattern [template = %x.param_patt.loc26_31.2 (constants.%x.param_patt.91d)]
// CHECK:STDOUT:     %x.patt.loc26_31.1: @Convert.%pattern_type (%pattern_type.51d1c4.2) = wrapper_binding_pattern x, %x.param_patt.loc26_31.1 [template = %x.patt.loc26_31.2 (constants.%x.patt.260)]
// CHECK:STDOUT:     %n.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%n.param_patt]
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = wrapper_binding_pattern n, %n.param_patt [concrete = constants.%n.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc26_24.1: type = splice_block %.loc26_24.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc26_24.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc26_22.2: type = symbolic_binding T, 0, template [template = %T.loc26_22.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %x.param: @Convert.%T.loc26_22.1 (%T.67db0b.1) = value_param call_param0
// CHECK:STDOUT:     %T.ref: type = name_ref T, %T.loc26_22.2 [template = %T.loc26_22.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %x: @Convert.%T.loc26_22.1 (%T.67db0b.1) = wrapper_binding x, %x.param
// CHECK:STDOUT:     %n.param: %i32 = value_param call_param1
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Convert(%T.loc26_22.2: type) {
// CHECK:STDOUT:   %T.patt.loc26_22.2: %pattern_type.e48 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc26_22.2 (constants.%T.patt.a4c109.1)]
// CHECK:STDOUT:   %T.loc26_22.1: type = symbolic_binding T, 0, template [template = %T.loc26_22.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc26_22.1 [template = %pattern_type (constants.%pattern_type.51d1c4.2)]
// CHECK:STDOUT:   %x.param_patt.loc26_31.2: @Convert.%pattern_type (%pattern_type.51d1c4.2) = value_param_pattern [template = %x.param_patt.loc26_31.2 (constants.%x.param_patt.91d)]
// CHECK:STDOUT:   %x.patt.loc26_31.2: @Convert.%pattern_type (%pattern_type.51d1c4.2) = wrapper_binding_pattern x, %x.param_patt.loc26_31.2 [template = %x.patt.loc26_31.2 (constants.%x.patt.260)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %T.loc26_22.1 [template = %require_complete (constants.%require_complete.9443dd.1)]
// CHECK:STDOUT:   %.loc27_19.3: <instruction> = convert_action %x.ref, constants.%Item, explicit_as [template]
// CHECK:STDOUT:   %.loc27_19.4: %Item = splice_inst %.loc27_19.3 [template = %.loc27_19.4 (constants.%.1066f5.1)]
// CHECK:STDOUT:   %.loc27_50.12: <instruction> = initialize_action %.loc27_19.1, constants.%Item, <unexpected>.inst{{[0-9A-F]+}}.loc27_50, constants.%inst.splice_block.426619.1, true [template]
// CHECK:STDOUT:   %.loc27_50.13: %Item = splice_inst %.loc27_50.12 [template = %.loc27_50.13 (constants.%.51ea51.1)]
// CHECK:STDOUT:   %.loc27_50.14: <instruction> = destroy_temporaries_action (%.loc27_50.12, %.loc27_19.3), invalid [template]
// CHECK:STDOUT:   %.loc27_50.15: %empty_tuple.type = splice_inst %.loc27_50.14 [template = %.loc27_50.15 (constants.%.7acf08.1)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: @Convert.%T.loc26_22.1 (%T.67db0b.1), %n.param: %i32) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %Take.ref: %Take.type = name_ref Take, file.%Take.decl [concrete = constants.%Take]
// CHECK:STDOUT:     %x.ref: @Convert.%T.loc26_22.1 (%T.67db0b.1) = name_ref x, %x
// CHECK:STDOUT:     %Item.ref: type = name_ref Item, file.%Item.decl [concrete = constants.%Item]
// CHECK:STDOUT:     %.loc27_19.1: %Item = splice_block %.loc27_19.2 [template = %.loc27_19.4 (constants.%.1066f5.1)] {
// CHECK:STDOUT:       %.loc27_50.11: ref %Holder = temporary_storage
// CHECK:STDOUT:       %.loc27_19.2: %Item = splice_inst %.loc27_19.3 [template = %.loc27_19.4 (constants.%.1066f5.1)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %n.ref: %i32 = name_ref n, %n
// CHECK:STDOUT:     %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:     %.loc27_50.1: ref %Item = class_element_access %.loc27_50.11, element2
// CHECK:STDOUT:     %Make.call: init %Item to %.loc27_50.1 = call %Make.ref()
// CHECK:STDOUT:     %.loc27_50.2: %struct_type.item.n.last.168 = struct_literal (%.loc27_19.1, %n.ref, %Make.call)
// CHECK:STDOUT:     %impl.elem0: %.0fb = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:     %bound_method.loc27_33.1: <bound method> = bound_method %n.ref, %impl.elem0
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc27_33.2: <bound method> = bound_method %n.ref, %specific_fn
// CHECK:STDOUT:     %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc27_33.2(%n.ref)
// CHECK:STDOUT:     %.loc27_50.3: ref %i32 = class_element_access %.loc27_50.11, element0
// CHECK:STDOUT:     %.loc27_50.4: init %i32 to %.loc27_50.3 = in_place_init %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:     %.loc27_50.5: %Item = splice_inst %.loc27_50.12 [template = %.loc27_50.13 (constants.%.51ea51.1)]
// CHECK:STDOUT:     %.loc27_50.6: init %Holder to %.loc27_50.11 = class_init (%.loc27_50.4, %.loc27_50.5, %Make.call)
// CHECK:STDOUT:     %.loc27_50.7: init %Holder = converted %.loc27_50.2, %.loc27_50.6
// CHECK:STDOUT:     %.loc27_50.8: ref %Holder = temporary %.loc27_50.11, %.loc27_50.7
// CHECK:STDOUT:     %.loc27_50.9: %Holder = acquire_value %.loc27_50.8
// CHECK:STDOUT:     %Take.call: init %empty_tuple.type = call %Take.ref(%.loc27_50.9)
// CHECK:STDOUT:     %.loc27_50.10: %empty_tuple.type = splice_inst %.loc27_50.14 [template = %.loc27_50.15 (constants.%.7acf08.1)]
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_33.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_33.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_50.1(%self.param: ref %struct_type.a.b) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_50.2(%self.param: ref %Item) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_50.3(%self.param: ref %struct_type.n.item.last.ccd) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_50.4(%self.param: ref %Holder) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Convert(constants.%T.67db0b.1) {
// CHECK:STDOUT:   %T.patt.loc26_22.2 => constants.%T.patt.a4c109.1
// CHECK:STDOUT:   %T.loc26_22.1 => constants.%T.67db0b.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d1c4.2
// CHECK:STDOUT:   %x.param_patt.loc26_31.2 => constants.%x.param_patt.91d
// CHECK:STDOUT:   %x.patt.loc26_31.2 => constants.%x.patt.260
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Convert(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc26_22.2 => constants.%T.patt.a4c109.1
// CHECK:STDOUT:   %T.loc26_22.1 => constants.%i32
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %x.param_patt.loc26_31.2 => constants.%x.param_patt.051
// CHECK:STDOUT:   %x.patt.loc26_31.2 => constants.%x.patt.0f7
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.f8a
// CHECK:STDOUT:   %.loc27_19.3 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc27_19.4 => <not constant>
// CHECK:STDOUT:   %.loc27_50.12 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc27_50.13 => <not constant>
// CHECK:STDOUT:   %.loc27_50.14 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc27_50.15 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Convert(bool) {
// CHECK:STDOUT:   %T.patt.loc26_22.2 => constants.%T.patt.a4c109.1
// CHECK:STDOUT:   %T.loc26_22.1 => bool
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.831
// CHECK:STDOUT:   %x.param_patt.loc26_31.2 => constants.%x.param_patt.37d
// CHECK:STDOUT:   %x.patt.loc26_31.2 => constants.%x.patt.e47
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.127
// CHECK:STDOUT:   %.loc27_19.3 => constants.%inst.splice_block.426619.13
// CHECK:STDOUT:   %.loc27_19.4 => <not constant>
// CHECK:STDOUT:   %.loc27_50.12 => constants.%inst.splice_block.426619.14
// CHECK:STDOUT:   %.loc27_50.13 => <not constant>
// CHECK:STDOUT:   %.loc27_50.14 => constants.%inst.splice_block.426619.15
// CHECK:STDOUT:   %.loc27_50.15 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
