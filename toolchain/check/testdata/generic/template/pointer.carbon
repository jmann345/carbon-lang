// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/pointer.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/pointer.carbon

// --- deref_param.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn Deref[template T: type](p: T) -> i32 {
  return *p;
}
//@dump-sem-ir-end

fn Use(n: i32*) -> i32 {
  return Deref(n);
}

// --- arrow_member.carbon
library "[[@TEST_NAME]]";

class Node {
  var n: i32;
}

class Link {
  var p: Node*;
}

fn Next[template T: type](x: T) -> i32 {
  return x.p->n;
}

fn Use(link: Link) -> i32 {
  return Next(link);
}

// --- addr_of_member.carbon
library "[[@TEST_NAME]]";

class Counter {
  var n: i32;
}

//@dump-sem-ir-begin
fn Read[template T: type](ref x: T) -> i32 {
  let p: i32* = &x.n;
  return *p;
}
//@dump-sem-ir-end

fn Use(ref c: Counter) -> i32 {
  return Read(ref c);
}

// --- deref_pointer_param.carbon
library "[[@TEST_NAME]]";

fn Deref[template T: type](p: T*) -> T {
  return *p;
}

fn Use(n: i32*) -> i32 {
  return Deref(n);
}

// --- todo_fail_deref_class_type_param.carbon
library "[[@TEST_NAME]]";
// TODO: since TP-2 (W-374) `C(T)` is a deferred `call_action`, so `*c` is a
// deferred dereference that only an instantiation diagnoses, and this split
// makes none (fork work item W-398).

class C(T: type) {
  var item: T;
}

fn F[template T: type](c: C(T)) -> T {
  return *c;
}

// --- fail_deref_non_pointer_on_instantiation.carbon
library "[[@TEST_NAME]]";

fn Deref[template T: type](p: T) -> i32 {
  return *p;
}

fn Use(n: i32) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_deref_non_pointer_on_instantiation.carbon:[[@LINE+12]]:10
  // CHECK:STDERR:        │   return *p;
  // CHECK:STDERR:        ·          ┬
  // CHECK:STDERR:        ·          ╰──┤ cannot dereference operand of non-pointer type `i32`
  // CHECK:STDERR:        ·             │ [DerefOfNonPointer]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Deref(n);
  // CHECK:STDERR:        ·          ━━┳━━
  // CHECK:STDERR:        ·            ┗━━┫ error: unable to monomorphize specific `Deref(i32)`
  // CHECK:STDERR:        ·               ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Deref(n);
}

// --- deref_const_param.carbon
library "[[@TEST_NAME]]";

fn Deref[template T: type](p: const T) -> i32 {
  return *p;
}

fn Use(n: i32*) -> i32 {
  return Deref(n as const (i32*));
}

// --- fail_arrow_non_pointer_on_instantiation.carbon
library "[[@TEST_NAME]]";

class Node {
  var n: i32;
}

fn Next[template T: type](x: T) -> i32 {
  return x->n;
}

fn Use(node: Node) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_arrow_non_pointer_on_instantiation.carbon:[[@LINE+12]]:10
  // CHECK:STDERR:        │   return x->n;
  // CHECK:STDERR:        ·           ─┬
  // CHECK:STDERR:        ·            ╰──┤ cannot apply `->` operator to non-pointer type `Node`
  // CHECK:STDERR:        ·               │ [ArrowOperatorOfNonPointer]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Next(node);
  // CHECK:STDERR:        ·          ━━┳━
  // CHECK:STDERR:        ·            ┗━━┫ error: unable to monomorphize specific `Next(Node)`
  // CHECK:STDERR:        ·               ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Next(node);
}

// --- fail_addr_of_value_on_instantiation.carbon
library "[[@TEST_NAME]]";

class Counter {
  var n: i32;
}

fn Read[template T: type](x: T) -> i32 {
  let p: i32* = &x.n;
  return *p;
}

fn Use(c: Counter) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_addr_of_value_on_instantiation.carbon:[[@LINE+12]]:10
  // CHECK:STDERR:        │   let p: i32* = &x.n;
  // CHECK:STDERR:        ·                 ──┬─
  // CHECK:STDERR:        ·                   ╰──┤ cannot take the address of non-reference expression
  // CHECK:STDERR:        ·                      │ [AddrOfNonRef]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Read(c);
  // CHECK:STDERR:        ·          ━━┳━
  // CHECK:STDERR:        ·            ┗━━┫ error: unable to monomorphize specific `Read(Counter)`
  // CHECK:STDERR:        ·               ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Read(c);
}

// --- fail_deref_as_type_on_instantiation.carbon
library "[[@TEST_NAME]]";

fn F[template T: type](p: T) -> i32 {
  let unused a: *p = 1;
  return 0;
}

fn Use(p: type*) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_deref_as_type_on_instantiation.carbon:[[@LINE+12]]:10
  // CHECK:STDERR:        │   let unused a: *p = 1;
  // CHECK:STDERR:        ·                 ─┬
  // CHECK:STDERR:        ·                  ╰──┤ expression is runtime; expected constant
  // CHECK:STDERR:        ·                     │ [EvalRequiresConstantValue]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return F(p);
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: unable to monomorphize specific `F(type*)`
  // CHECK:STDERR:        ·             ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return F(p);
}

// --- fail_pointee_type_on_instantiation.carbon
library "[[@TEST_NAME]]";

fn MakeT(unused n: i32) -> type { return i32; }

fn F[template T: type](x: T, y: i32*) -> i32 {
  let unused a: MakeT(x)* = y;
  return 0;
}

fn Use(n: i32, p: i32*) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_pointee_type_on_instantiation.carbon:[[@LINE+12]]:10
  // CHECK:STDERR:        │   let unused a: MakeT(x)* = y;
  // CHECK:STDERR:        ·                 ────┬────
  // CHECK:STDERR:        ·                     ╰──┤ expression is runtime; expected constant
  // CHECK:STDERR:        ·                        │ [EvalRequiresConstantValue]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return F(n, p);
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: unable to monomorphize specific `F(i32)`
  // CHECK:STDERR:        ·             ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return F(n, p);
}

// CHECK:STDOUT: --- deref_param.carbon = $deref_param
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.9a5: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.3a0592.1: %pattern_type.9a5 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67db0b.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d: type = pattern_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %p.param_patt.e58: %pattern_type.51d = value_param_pattern [template]
// CHECK:STDOUT:   %p.patt.0ba: %pattern_type.51d = wrapper_binding_pattern p, %p.param_patt.e58 [template]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Deref.type: type = fn_type @Deref [concrete]
// CHECK:STDOUT:   %Deref: %Deref.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.944: <witness> = require_complete_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %.6c8: type = type_of_inst @Deref.%.loc5_10.3 [template]
// CHECK:STDOUT:   %.5d5: %.6c8 = splice_inst @Deref.%.loc5_10.3 [template]
// CHECK:STDOUT:   %.25d: %i32 = splice_inst @Deref.%.loc5_12.3 [template]
// CHECK:STDOUT:   %.8cf: %empty_tuple.type = splice_inst @Deref.%.loc5_12.5 [template]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.7dc: type = pattern_type %ptr.a17 [concrete]
// CHECK:STDOUT:   %p.param_patt.3c8: %pattern_type.7dc = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt.09a: %pattern_type.7dc = wrapper_binding_pattern p, %p.param_patt.3c8 [concrete]
// CHECK:STDOUT:   %complete_type.1b1: <witness> = complete_type_witness %ptr.a17 [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.fbf: ref %i32 = splice_block %.270 {
// CHECK:STDOUT:       %.af6: %ptr.a17 = specific_inst @Deref.%p.ref, @Deref(%ptr.a17)
// CHECK:STDOUT:       %.270: ref %i32 = deref %.af6
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.5c1: init %i32 = splice_block %Int.as.Copy.impl.Op.call {
// CHECK:STDOUT:       %.68c: %i32 = acquire_value %.fbf
// CHECK:STDOUT:       %impl.elem0.5a8: %.2b9 = impl_witness_access %Copy.impl_witness.8af, element0 [concrete = %Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:       %bound_method.6dc: <bound method> = bound_method %.68c, %impl.elem0.5a8
// CHECK:STDOUT:       %specific_fn: <specific function> = specific_function %impl.elem0.5a8, @Int.as.Copy.impl.Op(%int_32) [concrete = %Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:       %bound_method.5df: <bound method> = bound_method %.68c, %specific_fn
// CHECK:STDOUT:       %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.5df(%.68c)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Deref.decl: %Deref.type = fn_decl @Deref [concrete = constants.%Deref] {
// CHECK:STDOUT:     %T.patt.loc4_20.1: %pattern_type.9a5 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc4_20.2 (constants.%T.patt.3a0592.1)]
// CHECK:STDOUT:     %p.param_patt.loc4_29.1: @Deref.%pattern_type (%pattern_type.51d) = value_param_pattern [template = %p.param_patt.loc4_29.2 (constants.%p.param_patt.e58)]
// CHECK:STDOUT:     %p.patt.loc4_29.1: @Deref.%pattern_type (%pattern_type.51d) = wrapper_binding_pattern p, %p.param_patt.loc4_29.1 [template = %p.patt.loc4_29.2 (constants.%p.patt.0ba)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc4_37: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %.loc4_22.1: type = splice_block %.loc4_22.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc4_22.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc4_20.2: type = symbolic_binding T, 0, template [template = %T.loc4_20.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %p.param: @Deref.%T.loc4_20.1 (%T.67db0b.1) = value_param call_param0
// CHECK:STDOUT:     %T.ref: type = name_ref T, %T.loc4_20.2 [template = %T.loc4_20.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %p: @Deref.%T.loc4_20.1 (%T.67db0b.1) = wrapper_binding p, %p.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Deref(%T.loc4_20.2: type) {
// CHECK:STDOUT:   %T.patt.loc4_20.2: %pattern_type.9a5 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc4_20.2 (constants.%T.patt.3a0592.1)]
// CHECK:STDOUT:   %T.loc4_20.1: type = symbolic_binding T, 0, template [template = %T.loc4_20.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc4_20.1 [template = %pattern_type (constants.%pattern_type.51d)]
// CHECK:STDOUT:   %p.param_patt.loc4_29.2: @Deref.%pattern_type (%pattern_type.51d) = value_param_pattern [template = %p.param_patt.loc4_29.2 (constants.%p.param_patt.e58)]
// CHECK:STDOUT:   %p.patt.loc4_29.2: @Deref.%pattern_type (%pattern_type.51d) = wrapper_binding_pattern p, %p.param_patt.loc4_29.2 [template = %p.patt.loc4_29.2 (constants.%p.patt.0ba)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %T.loc4_20.1 [template = %require_complete (constants.%require_complete.944)]
// CHECK:STDOUT:   %.loc5_10.3: <instruction> = pointer_dereference_action %p.ref, false [template]
// CHECK:STDOUT:   %.loc5_10.4: type = type_of_inst %.loc5_10.3 [template = %.loc5_10.4 (constants.%.6c8)]
// CHECK:STDOUT:   %.loc5_10.5: @Deref.%.loc5_10.4 (%.6c8) = splice_inst %.loc5_10.3 [template = %.loc5_10.5 (constants.%.5d5)]
// CHECK:STDOUT:   %.loc5_12.3: <instruction> = convert_action %.loc5_10.2, constants.%i32, element10 [template]
// CHECK:STDOUT:   %.loc5_12.4: %i32 = splice_inst %.loc5_12.3 [template = %.loc5_12.4 (constants.%.25d)]
// CHECK:STDOUT:   %.loc5_12.5: <instruction> = destroy_temporaries_action (%.loc5_12.3, %.loc5_10.3), invalid [template]
// CHECK:STDOUT:   %.loc5_12.6: %empty_tuple.type = splice_inst %.loc5_12.5 [template = %.loc5_12.6 (constants.%.8cf)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%p.param: @Deref.%T.loc4_20.1 (%T.67db0b.1)) -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %p.ref: @Deref.%T.loc4_20.1 (%T.67db0b.1) = name_ref p, %p
// CHECK:STDOUT:     %.loc5_10.1: type = type_of_inst %.loc5_10.3 [template = %.loc5_10.4 (constants.%.6c8)]
// CHECK:STDOUT:     %.loc5_10.2: @Deref.%.loc5_10.4 (%.6c8) = splice_inst %.loc5_10.3 [template = %.loc5_10.5 (constants.%.5d5)]
// CHECK:STDOUT:     %.loc5_12.1: %i32 = splice_inst %.loc5_12.3 [template = %.loc5_12.4 (constants.%.25d)]
// CHECK:STDOUT:     %.loc5_12.2: %empty_tuple.type = splice_inst %.loc5_12.5 [template = %.loc5_12.6 (constants.%.8cf)]
// CHECK:STDOUT:     return %.loc5_12.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Deref(constants.%T.67db0b.1) {
// CHECK:STDOUT:   %T.patt.loc4_20.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc4_20.1 => constants.%T.67db0b.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d
// CHECK:STDOUT:   %p.param_patt.loc4_29.2 => constants.%p.param_patt.e58
// CHECK:STDOUT:   %p.patt.loc4_29.2 => constants.%p.patt.0ba
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Deref(constants.%ptr.a17) {
// CHECK:STDOUT:   %T.patt.loc4_20.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc4_20.1 => constants.%ptr.a17
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.7dc
// CHECK:STDOUT:   %p.param_patt.loc4_29.2 => constants.%p.param_patt.3c8
// CHECK:STDOUT:   %p.patt.loc4_29.2 => constants.%p.patt.09a
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.1b1
// CHECK:STDOUT:   %.loc5_10.3 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc5_10.4 => constants.%i32
// CHECK:STDOUT:   %.loc5_10.5 => <not constant>
// CHECK:STDOUT:   %.loc5_12.3 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc5_12.4 => <not constant>
// CHECK:STDOUT:   %.loc5_12.5 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc5_12.6 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- addr_of_member.carbon = $addr_of_member
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Counter: type = class_type @Counter [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %Counter.elem: type = unbound_element_type %Counter, %i32 [concrete]
// CHECK:STDOUT:   %struct_type.n: type = struct_type {.n: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.31e: <witness> = complete_type_witness %struct_type.n [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.9a5: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.3a0592.1: %pattern_type.9a5 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67db0b.1: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d: type = pattern_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %x.param_patt.2ca: %pattern_type.51d = ref_param_pattern [template]
// CHECK:STDOUT:   %x.patt.c65: %pattern_type.51d = wrapper_binding_pattern x, %x.param_patt.2ca [template]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Read.type: type = fn_type @Read [concrete]
// CHECK:STDOUT:   %Read: %Read.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.944: <witness> = require_complete_type %T.67db0b.1 [template]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.7dc: type = pattern_type %ptr.a17 [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.7dc = value_binding_pattern p [concrete]
// CHECK:STDOUT:   %.237: type = type_of_inst @Read.%.loc9_19.3 [template]
// CHECK:STDOUT:   %.f96: %.237 = splice_inst @Read.%.loc9_19.3 [template]
// CHECK:STDOUT:   %ptr.a80: type = ptr_type %.237 [template]
// CHECK:STDOUT:   %.1e6: %ptr.a80 = splice_inst @Read.%.loc9_17.4 [template]
// CHECK:STDOUT:   %.62e: %ptr.a17 = splice_inst @Read.%.loc9_17.6 [template]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %.d93: %empty_tuple.type = splice_inst @Read.%.loc9_17.8 [template]
// CHECK:STDOUT:   %pattern_type.f85: type = pattern_type %Counter [concrete]
// CHECK:STDOUT:   %x.param_patt.3ba: %pattern_type.f85 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.2b1: %pattern_type.f85 = wrapper_binding_pattern x, %x.param_patt.3ba [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.0c6: ref %i32 = splice_block %.b83 {
// CHECK:STDOUT:       %.7bc: ref %Counter = specific_inst @Read.%x.ref, @Read(%Counter)
// CHECK:STDOUT:       %n.ref: %Counter.elem = name_ref n, @Counter.%field_decl [concrete = @Counter.%field_decl]
// CHECK:STDOUT:       %.b83: ref %i32 = class_element_access %.7bc, element0
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.addr_of: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %addr: %ptr.a17 = addr_of %.0c6
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.3cb: %ptr.a17 = splice_block %addr {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Read.decl: %Read.type = fn_decl @Read [concrete = constants.%Read] {
// CHECK:STDOUT:     %T.patt.loc8_19.1: %pattern_type.9a5 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc8_19.2 (constants.%T.patt.3a0592.1)]
// CHECK:STDOUT:     %x.param_patt.loc8_32.1: @Read.%pattern_type (%pattern_type.51d) = ref_param_pattern [template = %x.param_patt.loc8_32.2 (constants.%x.param_patt.2ca)]
// CHECK:STDOUT:     %x.patt.loc8_32.1: @Read.%pattern_type (%pattern_type.51d) = wrapper_binding_pattern x, %x.param_patt.loc8_32.1 [template = %x.patt.loc8_32.2 (constants.%x.patt.c65)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc8 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc8: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc8_40: Core.Form = init_form %i32.loc8 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %.loc8_21.1: type = splice_block %.loc8_21.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc8_21.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc8_19.2: type = symbolic_binding T, 0, template [template = %T.loc8_19.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %x.param: ref @Read.%T.loc8_19.1 (%T.67db0b.1) = ref_param call_param0
// CHECK:STDOUT:     %T.ref: type = name_ref T, %T.loc8_19.2 [template = %T.loc8_19.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:     %x: ref @Read.%T.loc8_19.1 (%T.67db0b.1) = wrapper_binding x, %x.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Read(%T.loc8_19.2: type) {
// CHECK:STDOUT:   %T.patt.loc8_19.2: %pattern_type.9a5 = symbolic_binding_pattern T, 0, template [template = %T.patt.loc8_19.2 (constants.%T.patt.3a0592.1)]
// CHECK:STDOUT:   %T.loc8_19.1: type = symbolic_binding T, 0, template [template = %T.loc8_19.1 (constants.%T.67db0b.1)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc8_19.1 [template = %pattern_type (constants.%pattern_type.51d)]
// CHECK:STDOUT:   %x.param_patt.loc8_32.2: @Read.%pattern_type (%pattern_type.51d) = ref_param_pattern [template = %x.param_patt.loc8_32.2 (constants.%x.param_patt.2ca)]
// CHECK:STDOUT:   %x.patt.loc8_32.2: @Read.%pattern_type (%pattern_type.51d) = wrapper_binding_pattern x, %x.param_patt.loc8_32.2 [template = %x.patt.loc8_32.2 (constants.%x.patt.c65)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %T.loc8_19.1 [template = %require_complete (constants.%require_complete.944)]
// CHECK:STDOUT:   %.loc9_19.3: <instruction> = access_member_action %x.ref, n [template]
// CHECK:STDOUT:   %.loc9_19.4: type = type_of_inst %.loc9_19.3 [template = %.loc9_19.4 (constants.%.237)]
// CHECK:STDOUT:   %.loc9_19.5: @Read.%.loc9_19.4 (%.237) = splice_inst %.loc9_19.3 [template = %.loc9_19.5 (constants.%.f96)]
// CHECK:STDOUT:   %.loc9_17.4: <instruction> = addr_of_action %.loc9_19.2 [template]
// CHECK:STDOUT:   %ptr.loc9_17: type = ptr_type %.loc9_19.4 [template = %ptr.loc9_17 (constants.%ptr.a80)]
// CHECK:STDOUT:   %.loc9_17.5: @Read.%ptr.loc9_17 (%ptr.a80) = splice_inst %.loc9_17.4 [template = %.loc9_17.5 (constants.%.1e6)]
// CHECK:STDOUT:   %.loc9_17.6: <instruction> = convert_to_value_action %.loc9_17.1, constants.%ptr.a17 [template]
// CHECK:STDOUT:   %.loc9_17.7: %ptr.a17 = splice_inst %.loc9_17.6 [template = %.loc9_17.7 (constants.%.62e)]
// CHECK:STDOUT:   %.loc9_17.8: <instruction> = destroy_temporaries_action (%.loc9_17.6, %.loc9_17.4, %.loc9_19.3), invalid [template]
// CHECK:STDOUT:   %.loc9_17.9: %empty_tuple.type = splice_inst %.loc9_17.8 [template = %.loc9_17.9 (constants.%.d93)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%x.param: ref @Read.%T.loc8_19.1 (%T.67db0b.1)) -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %x.ref: ref @Read.%T.loc8_19.1 (%T.67db0b.1) = name_ref x, %x
// CHECK:STDOUT:     %.loc9_19.1: type = type_of_inst %.loc9_19.3 [template = %.loc9_19.4 (constants.%.237)]
// CHECK:STDOUT:     %.loc9_19.2: @Read.%.loc9_19.4 (%.237) = splice_inst %.loc9_19.3 [template = %.loc9_19.5 (constants.%.f96)]
// CHECK:STDOUT:     %.loc9_17.1: @Read.%ptr.loc9_17 (%ptr.a80) = splice_inst %.loc9_17.4 [template = %.loc9_17.5 (constants.%.1e6)]
// CHECK:STDOUT:     %.loc9_17.2: %ptr.a17 = splice_inst %.loc9_17.6 [template = %.loc9_17.7 (constants.%.62e)]
// CHECK:STDOUT:     %.loc9_13: type = splice_block %ptr.loc9_13 [concrete = constants.%ptr.a17] {
// CHECK:STDOUT:       %i32.loc9: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %ptr.loc9_13: type = ptr_type %i32.loc9 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %ptr.a17 = wrapper_binding p, %.loc9_17.2
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %p.patt: %pattern_type.7dc = value_binding_pattern p [concrete = constants.%p.patt]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p.ref: %ptr.a17 = name_ref p, %p
// CHECK:STDOUT:     %.loc10_10.1: ref %i32 = deref %p.ref
// CHECK:STDOUT:     %.loc10_10.2: %i32 = acquire_value %.loc10_10.1
// CHECK:STDOUT:     %impl.elem0: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:     %bound_method.loc10_10.1: <bound method> = bound_method %.loc10_10.2, %impl.elem0
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc10_10.2: <bound method> = bound_method %.loc10_10.2, %specific_fn
// CHECK:STDOUT:     %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc10_10.2(%.loc10_10.2)
// CHECK:STDOUT:     %.loc9_17.3: %empty_tuple.type = splice_inst %.loc9_17.8 [template = %.loc9_17.9 (constants.%.d93)]
// CHECK:STDOUT:     return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Read(constants.%T.67db0b.1) {
// CHECK:STDOUT:   %T.patt.loc8_19.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc8_19.1 => constants.%T.67db0b.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d
// CHECK:STDOUT:   %x.param_patt.loc8_32.2 => constants.%x.param_patt.2ca
// CHECK:STDOUT:   %x.patt.loc8_32.2 => constants.%x.patt.c65
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Read(constants.%Counter) {
// CHECK:STDOUT:   %T.patt.loc8_19.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc8_19.1 => constants.%Counter
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.f85
// CHECK:STDOUT:   %x.param_patt.loc8_32.2 => constants.%x.param_patt.3ba
// CHECK:STDOUT:   %x.patt.loc8_32.2 => constants.%x.patt.2b1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.31e
// CHECK:STDOUT:   %.loc9_19.3 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc9_19.4 => constants.%i32
// CHECK:STDOUT:   %.loc9_19.5 => <not constant>
// CHECK:STDOUT:   %.loc9_17.4 => constants.%inst.addr_of
// CHECK:STDOUT:   %ptr.loc9_17 => constants.%ptr.a17
// CHECK:STDOUT:   %.loc9_17.5 => <not constant>
// CHECK:STDOUT:   %.loc9_17.6 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc9_17.7 => <not constant>
// CHECK:STDOUT:   %.loc9_17.8 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc9_17.9 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
