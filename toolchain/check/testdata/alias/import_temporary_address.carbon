// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// EXTRA-ARGS: --dump-sem-ir-ranges=only
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/alias/import_temporary_address.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/alias/import_temporary_address.carbon

// --- owner.carbon

library "[[@TEST_NAME]]";

class Row {
  var pair: (i32, {.n: i32});

  eval fn Address(ref self) -> Row* { return &self; }
  eval fn Last(ref self) -> i32* { return &self.pair.1.n; }
}

var named: Row = {.pair = (1, {.n = 2})};
var fixed: const i32 = 3;
alias NamedField = &named.pair.1.n;
alias Fixed = &fixed;

alias Object = {.pair = (1, {.n = 2})} as Row;
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_whole.carbon [InImport]
// CHECK:STDERR:        ├─┤ owner.carbon:[[@LINE+9]]:7
// CHECK:STDERR: ->     │ alias Whole = ({.pair = (1, {.n = 2})} as Row).Address();
// CHECK:STDERR:        ·       ━━┳━━
// CHECK:STDERR:        · ┏━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `importing the address of a temporary or one of its subobjects`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
alias Whole = ({.pair = (1, {.n = 2})} as Row).Address();
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_field.carbon [InImport]
// CHECK:STDERR:        ├─┤ owner.carbon:[[@LINE+9]]:7
// CHECK:STDERR: ->     │ alias Part = ({.pair = (1, {.n = 2})} as Row).Last();
// CHECK:STDERR:        ·       ━━┳━
// CHECK:STDERR:        · ┏━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `importing the address of a temporary or one of its subobjects`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
alias Part = ({.pair = (1, {.n = 2})} as Row).Last();

// No import is needed to use the pointer in its own file.
fn Local() -> i32* { return Part; }

// --- client.carbon

library "[[@TEST_NAME]]";

import library "owner";

// Named storage keeps its identity. Reading a field of an imported
// constant object does not import an address.
//@dump-sem-ir-begin
fn Named() -> i32* { return NamedField; }
fn FixedAddress() -> const i32* { return Fixed; }
fn Value() -> i32 { return Object.pair.1.n; }
fn ThroughOwner() -> i32* { return Local(); }
//@dump-sem-ir-end

// --- fail_todo_whole.carbon

library "[[@TEST_NAME]]";

import library "owner";

fn Use() -> Row* { return Whole; }

// --- fail_todo_field.carbon

library "[[@TEST_NAME]]";

import library "owner";

fn Use() -> i32* { return Part; }

// CHECK:STDOUT: --- client.carbon = $client
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %.43c: Core.Form = init_form %ptr.a17 [concrete]
// CHECK:STDOUT:   %pattern_type.7dc: type = pattern_type %ptr.a17 [concrete]
// CHECK:STDOUT:   %return.param_patt.6e5: %pattern_type.7dc = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.1b4: %pattern_type.7dc = return_slot_pattern %return.param_patt.6e5, %ptr.a17 [concrete]
// CHECK:STDOUT:   %Named.type: type = fn_type @Named [concrete]
// CHECK:STDOUT:   %Named: %Named.type = struct_value () [concrete]
// CHECK:STDOUT:   %Row: type = class_type @Row [concrete]
// CHECK:STDOUT:   %struct_type.n: type = struct_type {.n: %i32} [concrete]
// CHECK:STDOUT:   %tuple.type.444: type = tuple_type (%i32, %struct_type.n) [concrete]
// CHECK:STDOUT:   %pattern_type.044: type = pattern_type %Row [concrete]
// CHECK:STDOUT:   %named.patt: %pattern_type.044 = ref_binding_pattern named [concrete]
// CHECK:STDOUT:   %named.var_patt: %pattern_type.044 = var_pattern %named.patt [concrete]
// CHECK:STDOUT:   %.d98: ref %tuple.type.444 = class_element_access imports.%named.var, element0 [concrete]
// CHECK:STDOUT:   %tuple.elem1.f1e: ref %struct_type.n = tuple_access %.d98, element1 [concrete]
// CHECK:STDOUT:   %.7de: ref %i32 = struct_access %tuple.elem1.f1e, element0 [concrete]
// CHECK:STDOUT:   %addr.1c0: %ptr.a17 = addr_of %.7de [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.656: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.d16: %ptr.as.Copy.impl.Op.type.656 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.3b2: <witness> = impl_witness imports.%Copy.impl_witness_table.661, @ptr.as.Copy.impl(%i32) [concrete]
// CHECK:STDOUT:   %Copy.facet.45d: %Copy.type = facet_value %ptr.a17, (%Copy.impl_witness.3b2) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.dcb: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.45d) [concrete]
// CHECK:STDOUT:   %.892: type = fn_type_with_self_type %Copy.WithSelf.Op.type.dcb, %Copy.facet.45d [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.590: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%i32) [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.6b2: %ptr.as.Copy.impl.Op.type.590 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.bound.b99: <bound method> = bound_method %addr.1c0, %ptr.as.Copy.impl.Op.6b2 [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.specific_fn.ea1: <specific function> = specific_function %ptr.as.Copy.impl.Op.6b2, @ptr.as.Copy.impl.Op(%i32) [concrete]
// CHECK:STDOUT:   %bound_method.1fb: <bound method> = bound_method %addr.1c0, %ptr.as.Copy.impl.Op.specific_fn.ea1 [concrete]
// CHECK:STDOUT:   %const.003: type = const_type %i32 [concrete]
// CHECK:STDOUT:   %ptr.75b: type = ptr_type %const.003 [concrete]
// CHECK:STDOUT:   %.ceb: Core.Form = init_form %ptr.75b [concrete]
// CHECK:STDOUT:   %pattern_type.6f6: type = pattern_type %ptr.75b [concrete]
// CHECK:STDOUT:   %return.param_patt.9af: %pattern_type.6f6 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.a78: %pattern_type.6f6 = return_slot_pattern %return.param_patt.9af, %ptr.75b [concrete]
// CHECK:STDOUT:   %FixedAddress.type: type = fn_type @FixedAddress [concrete]
// CHECK:STDOUT:   %FixedAddress: %FixedAddress.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.a76: type = pattern_type %const.003 [concrete]
// CHECK:STDOUT:   %fixed.patt: %pattern_type.a76 = ref_binding_pattern fixed [concrete]
// CHECK:STDOUT:   %fixed.var_patt: %pattern_type.a76 = var_pattern %fixed.patt [concrete]
// CHECK:STDOUT:   %addr.a66: %ptr.75b = addr_of imports.%fixed.var [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.842: <witness> = impl_witness imports.%Copy.impl_witness_table.661, @ptr.as.Copy.impl(%const.003) [concrete]
// CHECK:STDOUT:   %Copy.facet.277: %Copy.type = facet_value %ptr.75b, (%Copy.impl_witness.842) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.652: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.277) [concrete]
// CHECK:STDOUT:   %.7be: type = fn_type_with_self_type %Copy.WithSelf.Op.type.652, %Copy.facet.277 [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.type.033: type = fn_type @ptr.as.Copy.impl.Op, @ptr.as.Copy.impl(%const.003) [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.442: %ptr.as.Copy.impl.Op.type.033 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.bound.74d: <bound method> = bound_method %addr.a66, %ptr.as.Copy.impl.Op.442 [concrete]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.specific_fn.df0: <specific function> = specific_function %ptr.as.Copy.impl.Op.442, @ptr.as.Copy.impl.Op(%const.003) [concrete]
// CHECK:STDOUT:   %bound_method.1c6: <bound method> = bound_method %addr.a66, %ptr.as.Copy.impl.Op.specific_fn.df0 [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Value.type: type = fn_type @Value [concrete]
// CHECK:STDOUT:   %Value: %Value.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_2: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %struct: %struct_type.n = struct_value (%int_2) [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %tuple.7e8: %tuple.type.444 = tuple_value (%int_1.68a, %struct) [concrete]
// CHECK:STDOUT:   %Row.val: %Row = struct_value (%tuple.7e8) [concrete]
// CHECK:STDOUT:   %.336: ref %Row = temporary invalid, %Row.val [concrete]
// CHECK:STDOUT:   %Row.elem: type = unbound_element_type %Row, %tuple.type.444 [concrete]
// CHECK:STDOUT:   %.120: ref %tuple.type.444 = class_element_access %.336, element0 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %tuple.elem1.355: ref %struct_type.n = tuple_access %.120, element1 [concrete]
// CHECK:STDOUT:   %.cb4: ref %i32 = struct_access %tuple.elem1.355, element0 [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.bound: <bound method> = bound_method %int_2, %Int.as.Copy.impl.Op.429 [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.230: <bound method> = bound_method %int_2, %Int.as.Copy.impl.Op.specific_fn [concrete]
// CHECK:STDOUT:   %ThroughOwner.type: type = fn_type @ThroughOwner [concrete]
// CHECK:STDOUT:   %ThroughOwner: %ThroughOwner.type = struct_value () [concrete]
// CHECK:STDOUT:   %Local.type: type = fn_type @Local [concrete]
// CHECK:STDOUT:   %Local: %Local.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.NamedField: %ptr.a17 = import_ref Main//owner, NamedField, loaded [concrete = constants.%addr.1c0]
// CHECK:STDOUT:   %Main.Fixed: %ptr.75b = import_ref Main//owner, Fixed, loaded [concrete = constants.%addr.a66]
// CHECK:STDOUT:   %Main.Object: ref %Row = import_ref Main//owner, Object, loaded [concrete = constants.%.336]
// CHECK:STDOUT:   %Main.Local: %Local.type = import_ref Main//owner, Local, loaded [concrete = constants.%Local]
// CHECK:STDOUT:   %Main.import_ref.d4c: %Row.elem = import_ref Main//owner, loc5_11, loaded [concrete = %field_decl]
// CHECK:STDOUT:   %Main.import_ref.46e: %pattern_type.044 = import_ref Main//owner, loc11_1, loaded [concrete = constants.%named.var_patt]
// CHECK:STDOUT:   %named.var: ref %Row = var_storage %Main.import_ref.46e [concrete]
// CHECK:STDOUT:   %Core.import_ref.e21: @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op.type (%ptr.as.Copy.impl.Op.type.656) = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.Copy.impl.%ptr.as.Copy.impl.Op (constants.%ptr.as.Copy.impl.Op.d16)]
// CHECK:STDOUT:   %Copy.impl_witness_table.661 = impl_witness_table (%Core.import_ref.e21), @ptr.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Main.import_ref.a14: %pattern_type.a76 = import_ref Main//owner, loc12_1, loaded [concrete = constants.%fixed.var_patt]
// CHECK:STDOUT:   %fixed.var: ref %const.003 = var_storage %Main.import_ref.a14 [concrete]
// CHECK:STDOUT:   %Main.import_ref.f6c = import_ref Main//owner, loc5_28, unloaded
// CHECK:STDOUT:   %field_decl: %Row.elem = field_decl pair, element0, %Main.import_ref.f6c [concrete] in {}
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Named.decl: %Named.type = fn_decl @Named [concrete = constants.%Named] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.7dc = out_param_pattern [concrete = constants.%return.param_patt.6e5]
// CHECK:STDOUT:     %return.patt: %pattern_type.7dc = return_slot_pattern %return.param_patt, %ptr [concrete = constants.%return.patt.1b4]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %ptr: type = ptr_type %i32 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:     %.loc9: Core.Form = init_form %ptr [concrete = constants.%.43c]
// CHECK:STDOUT:     %return.param: ref %ptr.a17 = out_param call_param0
// CHECK:STDOUT:     %return: ref %ptr.a17 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %FixedAddress.decl: %FixedAddress.type = fn_decl @FixedAddress [concrete = constants.%FixedAddress] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.6f6 = out_param_pattern [concrete = constants.%return.param_patt.9af]
// CHECK:STDOUT:     %return.patt: %pattern_type.6f6 = return_slot_pattern %return.param_patt, %ptr [concrete = constants.%return.patt.a78]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %const: type = const_type %i32 [concrete = constants.%const.003]
// CHECK:STDOUT:     %ptr: type = ptr_type %const [concrete = constants.%ptr.75b]
// CHECK:STDOUT:     %.loc10: Core.Form = init_form %ptr [concrete = constants.%.ceb]
// CHECK:STDOUT:     %return.param: ref %ptr.75b = out_param call_param0
// CHECK:STDOUT:     %return: ref %ptr.75b = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Value.decl: %Value.type = fn_decl @Value [concrete = constants.%Value] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc11_15: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ThroughOwner.decl: %ThroughOwner.type = fn_decl @ThroughOwner [concrete = constants.%ThroughOwner] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.7dc = out_param_pattern [concrete = constants.%return.param_patt.6e5]
// CHECK:STDOUT:     %return.patt: %pattern_type.7dc = return_slot_pattern %return.param_patt, %ptr [concrete = constants.%return.patt.1b4]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %ptr: type = ptr_type %i32 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:     %.loc12: Core.Form = init_form %ptr [concrete = constants.%.43c]
// CHECK:STDOUT:     %return.param: ref %ptr.a17 = out_param call_param0
// CHECK:STDOUT:     %return: ref %ptr.a17 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Named() -> out %return.param: %ptr.a17 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %NamedField.ref: %ptr.a17 = name_ref NamedField, imports.%Main.NamedField [concrete = constants.%addr.1c0]
// CHECK:STDOUT:   %impl.elem0: %.892 = impl_witness_access constants.%Copy.impl_witness.3b2, element0 [concrete = constants.%ptr.as.Copy.impl.Op.6b2]
// CHECK:STDOUT:   %bound_method.loc9_29.1: <bound method> = bound_method %NamedField.ref, %impl.elem0 [concrete = constants.%ptr.as.Copy.impl.Op.bound.b99]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @ptr.as.Copy.impl.Op(constants.%i32) [concrete = constants.%ptr.as.Copy.impl.Op.specific_fn.ea1]
// CHECK:STDOUT:   %bound_method.loc9_29.2: <bound method> = bound_method %NamedField.ref, %specific_fn [concrete = constants.%bound_method.1fb]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.call: init %ptr.a17 = call %bound_method.loc9_29.2(%NamedField.ref) [concrete = constants.%addr.1c0]
// CHECK:STDOUT:   return %ptr.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @FixedAddress() -> out %return.param: %ptr.75b {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Fixed.ref: %ptr.75b = name_ref Fixed, imports.%Main.Fixed [concrete = constants.%addr.a66]
// CHECK:STDOUT:   %impl.elem0: %.7be = impl_witness_access constants.%Copy.impl_witness.842, element0 [concrete = constants.%ptr.as.Copy.impl.Op.442]
// CHECK:STDOUT:   %bound_method.loc10_42.1: <bound method> = bound_method %Fixed.ref, %impl.elem0 [concrete = constants.%ptr.as.Copy.impl.Op.bound.74d]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @ptr.as.Copy.impl.Op(constants.%const.003) [concrete = constants.%ptr.as.Copy.impl.Op.specific_fn.df0]
// CHECK:STDOUT:   %bound_method.loc10_42.2: <bound method> = bound_method %Fixed.ref, %specific_fn [concrete = constants.%bound_method.1c6]
// CHECK:STDOUT:   %ptr.as.Copy.impl.Op.call: init %ptr.75b = call %bound_method.loc10_42.2(%Fixed.ref) [concrete = constants.%addr.a66]
// CHECK:STDOUT:   return %ptr.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Value() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Object.ref: ref %Row = name_ref Object, imports.%Main.Object [concrete = constants.%.336]
// CHECK:STDOUT:   %pair.ref: %Row.elem = name_ref pair, imports.%Main.import_ref.d4c [concrete = imports.%field_decl]
// CHECK:STDOUT:   %.loc11_34: ref %tuple.type.444 = class_element_access %Object.ref, element0 [concrete = constants.%.120]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %tuple.elem1: ref %struct_type.n = tuple_access %.loc11_34, element1 [concrete = constants.%tuple.elem1.355]
// CHECK:STDOUT:   %.loc11_41.1: ref %i32 = struct_access %tuple.elem1, element0 [concrete = constants.%.cb4]
// CHECK:STDOUT:   %.loc11_41.2: %i32 = acquire_value %.loc11_41.1 [concrete = constants.%int_2]
// CHECK:STDOUT:   %impl.elem0: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc11_41.1: <bound method> = bound_method %.loc11_41.2, %impl.elem0 [concrete = constants.%Int.as.Copy.impl.Op.bound]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc11_41.2: <bound method> = bound_method %.loc11_41.2, %specific_fn [concrete = constants.%bound_method.230]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc11_41.2(%.loc11_41.2) [concrete = constants.%int_2]
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @ThroughOwner() -> out %return.param: %ptr.a17 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Local.ref: %Local.type = name_ref Local, imports.%Main.Local [concrete = constants.%Local]
// CHECK:STDOUT:   %Local.call: init %ptr.a17 = call %Local.ref()
// CHECK:STDOUT:   return %Local.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
