// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=only
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/return/designator.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/return/designator.carbon

// A designator that starts a returned expression names a member of the
// declared return type, the type known from context
// (docs/design/error_handling.md, "Constructing results").

// --- choice.carbon
library "[[@TEST_NAME]]";

choice Shape {
  Dot,
  Circle(radius: i32),
}

//@dump-sem-ir-begin
fn MakeDot() -> Shape { return .Dot; }
fn MakeCircle(r: i32) -> Shape { return .Circle(r); }
//@dump-sem-ir-end

// --- class_function.carbon
library "[[@TEST_NAME]]";

class C {
  var a: i32;
  fn Make(a: i32) -> C { return {.a = a}; }
}

//@dump-sem-ir-begin
fn F() -> C { return .Make(1); }
//@dump-sem-ir-end

// --- generic.carbon
library "[[@TEST_NAME]]";

class Box(T: type) {
  fn Empty() -> Self { return {}; }
}

//@dump-sem-ir-begin
fn F(generic T: type) -> Box(T) { return .Empty(); }
//@dump-sem-ir-end

// --- parenthesized.carbon
library "[[@TEST_NAME]]";

choice Shape { Dot }

// As for `return Shape.Dot`, parentheses don't change what the member is.
//@dump-sem-ir-begin
fn F() -> Shape { return (.Dot); }
//@dump-sem-ir-end

// --- fail_not_first.carbon
library "[[@TEST_NAME]]";

choice Shape { Dot }

fn Take(s: Shape) -> Shape { return s; }

// Only the start of the returned expression has the return type as its
// context. An argument has its parameter's type as context, which this does
// not implement.
fn F() -> Shape {
  // CHECK:STDERR:        ╭─┤ fail_not_first.carbon:[[@LINE+10]]:15
  // CHECK:STDERR: ->     │   return Take(.Dot);
  // CHECK:STDERR:        ·               ━━┳━
  // CHECK:STDERR:        ·                 ┗━━┫ error: name `.Self` not found [NameNotFound]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ fail_not_first.carbon
  // CHECK:STDERR:        · ╰──┤ designator may only be used when `.Self` is in scope
  // CHECK:STDERR:        ·    │ [NoPeriodSelfForDesignator]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Take(.Dot);
}

// --- fail_deduced.carbon
library "[[@TEST_NAME]]";

choice Shape { Dot }

// A deduced return type is not known in the returned expression.
// CHECK:STDERR:        ╭─┤ fail_deduced.carbon:[[@LINE+10]]:25
// CHECK:STDERR: ->     │ fn F() -> auto { return .Dot; }
// CHECK:STDERR:        ·                         ━━┳━
// CHECK:STDERR:        ·                           ┗━━┫ error: name `.Self` not found [NameNotFound]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ fail_deduced.carbon
// CHECK:STDERR:        · ╰──┤ designator may only be used when `.Self` is in scope
// CHECK:STDERR:        ·    │ [NoPeriodSelfForDesignator]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F() -> auto { return .Dot; }

// --- fail_unknown_member.carbon
library "[[@TEST_NAME]]";

choice Shape { Dot }

// CHECK:STDERR:        ╭─┤ fail_unknown_member.carbon:[[@LINE+7]]:26
// CHECK:STDERR: ->     │ fn F() -> Shape { return .Square; }
// CHECK:STDERR:        ·                          ━━┳━━━━
// CHECK:STDERR:        ·                            ┗━━┫ error: member name `Square` not found in `Shape`
// CHECK:STDERR:        ·                               ┃        [MemberNameNotFoundInInstScope]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F() -> Shape { return .Square; }

// CHECK:STDOUT: --- choice.carbon = $choice
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Shape: type = class_type @Shape [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.3d3: type = custom_layout_type {size=4, align=4, .Circle@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %uninit: %.3d3 = uninitialized_value [concrete]
// CHECK:STDOUT:   %Shape.val: %Shape = struct_value (%int_0.97a, %uninit) [concrete]
// CHECK:STDOUT:   %.521: Core.Form = init_form %Shape [concrete]
// CHECK:STDOUT:   %pattern_type.6e5: type = pattern_type %Shape [concrete]
// CHECK:STDOUT:   %return.param_patt.14c: %pattern_type.6e5 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.634: %pattern_type.6e5 = return_slot_pattern %return.param_patt.14c, %Shape [concrete]
// CHECK:STDOUT:   %Shape.Circle.type: type = fn_type @Shape.Circle [concrete]
// CHECK:STDOUT:   %Shape.Circle: %Shape.Circle.type = struct_value () [concrete]
// CHECK:STDOUT:   %MakeDot.type: type = fn_type @MakeDot [concrete]
// CHECK:STDOUT:   %MakeDot: %MakeDot.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.2ae: type = fn_type @Copy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.5ce: %Copy.WithSelf.Op.type.2ae = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.579: <witness> = custom_witness (%Copy.WithSelf.Op.5ce), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.e0d: %Copy.type = facet_value %Shape, (%custom_witness.579) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.273: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.e0d) [concrete]
// CHECK:STDOUT:   %.b4c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.273, %Copy.facet.e0d [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.bound: <bound method> = bound_method %Shape.val, %Copy.WithSelf.Op.5ce [concrete]
// CHECK:STDOUT:   %r.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt: %pattern_type.d94 = wrapper_binding_pattern r, %r.param_patt [concrete]
// CHECK:STDOUT:   %MakeCircle.type: type = fn_type @MakeCircle [concrete]
// CHECK:STDOUT:   %MakeCircle: %MakeCircle.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %Shape.Circle.decl: %Shape.Circle.type = fn_decl @Shape.Circle [concrete = constants.%Shape.Circle] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %MakeDot.decl: %MakeDot.type = fn_decl @MakeDot [concrete = constants.%MakeDot] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.6e5 = out_param_pattern [concrete = constants.%return.param_patt.14c]
// CHECK:STDOUT:     %return.patt: %pattern_type.6e5 = return_slot_pattern %return.param_patt, %Shape.ref [concrete = constants.%return.patt.634]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Shape.ref: type = name_ref Shape, file.%Shape.decl [concrete = constants.%Shape]
// CHECK:STDOUT:     %.loc9_17.2: Core.Form = init_form %Shape.ref [concrete = constants.%.521]
// CHECK:STDOUT:     %return.param: ref %Shape = out_param call_param0
// CHECK:STDOUT:     %return: ref %Shape = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %MakeCircle.decl: %MakeCircle.type = fn_decl @MakeCircle [concrete = constants.%MakeCircle] {
// CHECK:STDOUT:     %r.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%r.param_patt]
// CHECK:STDOUT:     %r.patt: %pattern_type.d94 = wrapper_binding_pattern r, %r.param_patt [concrete = constants.%r.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.6e5 = out_param_pattern [concrete = constants.%return.param_patt.14c]
// CHECK:STDOUT:     %return.patt: %pattern_type.6e5 = return_slot_pattern %return.param_patt, %Shape.ref [concrete = constants.%return.patt.634]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Shape.ref: type = name_ref Shape, file.%Shape.decl [concrete = constants.%Shape]
// CHECK:STDOUT:     %.loc10_26.2: Core.Form = init_form %Shape.ref [concrete = constants.%.521]
// CHECK:STDOUT:     %r.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %r: %i32 = wrapper_binding r, %r.param
// CHECK:STDOUT:     %return.param: ref %Shape = out_param call_param1
// CHECK:STDOUT:     %return: ref %Shape = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @MakeDot() -> out %return.param: %Shape {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Dot.ref: %Shape = name_ref Dot, @Shape.%Dot [concrete = constants.%Shape.val]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0: %.b4c = impl_witness_access constants.%custom_witness.579, element0 [concrete = constants.%Copy.WithSelf.Op.5ce]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %Dot.ref, %impl.elem0 [concrete = constants.%Copy.WithSelf.Op.bound]
// CHECK:STDOUT:   %.loc9_17.1: ref %Shape = splice_block %return.param {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call: init %Shape to %.loc9_17.1 = call %bound_method(%Dot.ref) [concrete = constants.%Shape.val]
// CHECK:STDOUT:   return %Copy.WithSelf.Op.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_32.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc9_32.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @MakeCircle(%r.param: %i32) -> out %return.param: %Shape {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Circle.ref: %Shape.Circle.type = name_ref Circle, generated.%Shape.Circle.decl [concrete = constants.%Shape.Circle]
// CHECK:STDOUT:   %r.ref: %i32 = name_ref r, %r
// CHECK:STDOUT:   %.loc10_26.1: ref %Shape = splice_block %return.param {}
// CHECK:STDOUT:   %Shape.Circle.call: init %Shape to %.loc10_26.1 = call %Circle.ref(%r.ref)
// CHECK:STDOUT:   return %Shape.Circle.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- class_function.carbon = $class_function
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.a44: Core.Form = init_form %C [concrete]
// CHECK:STDOUT:   %pattern_type.98b: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %return.param_patt.89a: %pattern_type.98b = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.e4a: %pattern_type.98b = return_slot_pattern %return.param_patt.89a, %C [concrete]
// CHECK:STDOUT:   %C.Make.type: type = fn_type @C.Make [concrete]
// CHECK:STDOUT:   %C.Make: %C.Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.6f5a: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5a), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.98b = out_param_pattern [concrete = constants.%return.param_patt.89a]
// CHECK:STDOUT:     %return.patt: %pattern_type.98b = return_slot_pattern %return.param_patt, %C.ref [concrete = constants.%return.patt.e4a]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %C.ref: type = name_ref C, file.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:     %.loc9_11.2: Core.Form = init_form %C.ref [concrete = constants.%.a44]
// CHECK:STDOUT:     %return.param: ref %C = out_param call_param0
// CHECK:STDOUT:     %return: ref %C = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() -> out %return.param: %C {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Make.ref: %C.Make.type = name_ref Make, @C.%C.Make.decl [concrete = constants.%C.Make]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc9_11.1: ref %C = splice_block %return.param {}
// CHECK:STDOUT:   %impl.elem0: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc9_28.1: <bound method> = bound_method %int_1, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc9_28.2: <bound method> = bound_method %int_1, %specific_fn [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc9_28.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc9_28.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc9_28.2: %i32 = converted %int_1, %.loc9_28.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %C.Make.call: init %C to %.loc9_11.1 = call %Make.ref(%.loc9_28.2)
// CHECK:STDOUT:   return %C.Make.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic.carbon = $generic
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Box.type: type = parameterized_class_name_type @Box [concrete]
// CHECK:STDOUT:   %Box.generic: %Box.type = struct_value () [concrete]
// CHECK:STDOUT:   %Box: type = class_type @Box, @Box(%T) [symbolic]
// CHECK:STDOUT:   %.f3a: Core.Form = init_form %Box [symbolic]
// CHECK:STDOUT:   %pattern_type.91f: type = pattern_type %Box [symbolic]
// CHECK:STDOUT:   %return.param_patt: %pattern_type.91f = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt: %pattern_type.91f = return_slot_pattern %return.param_patt, %Box [symbolic]
// CHECK:STDOUT:   %Box.Empty.type: type = fn_type @Box.Empty, @Box(%T) [symbolic]
// CHECK:STDOUT:   %Box.Empty: %Box.Empty.type = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %Box [symbolic]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %Box.Empty.specific_fn: <specific function> = specific_function %Box.Empty, @Box.Empty(%T) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %T.patt.loc8_15.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc8_15.2 (constants.%T.patt)]
// CHECK:STDOUT:     %return.param_patt.loc8_31.1: @F.%pattern_type (%pattern_type.91f) = out_param_pattern [symbolic = %return.param_patt.loc8_31.2 (constants.%return.param_patt)]
// CHECK:STDOUT:     %return.patt.loc8_23.1: @F.%pattern_type (%pattern_type.91f) = return_slot_pattern %return.param_patt.loc8_31.1, %Box.loc8_31.2 [symbolic = %return.patt.loc8_23.2 (constants.%return.patt)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Box.ref: %Box.type = name_ref Box, file.%Box.decl [concrete = constants.%Box.generic]
// CHECK:STDOUT:     %T.ref: type = name_ref T, %T.loc8_15.2 [symbolic = %T.loc8_15.1 (constants.%T)]
// CHECK:STDOUT:     %Box.loc8_31.2: type = class_type @Box, @Box(constants.%T) [symbolic = %Box.loc8_31.1 (constants.%Box)]
// CHECK:STDOUT:     %.loc8_31.3: Core.Form = init_form %Box.loc8_31.2 [symbolic = %.loc8_31.2 (constants.%.f3a)]
// CHECK:STDOUT:     %.loc8_17.1: type = splice_block %.loc8_17.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc8_17.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc8_15.2: type = symbolic_binding T, 0 [symbolic = %T.loc8_15.1 (constants.%T)]
// CHECK:STDOUT:     %return.param: ref @F.%Box.loc8_31.1 (%Box) = out_param call_param0
// CHECK:STDOUT:     %return: ref @F.%Box.loc8_31.1 (%Box) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%T.loc8_15.2: type) {
// CHECK:STDOUT:   %T.patt.loc8_15.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc8_15.2 (constants.%T.patt)]
// CHECK:STDOUT:   %T.loc8_15.1: type = symbolic_binding T, 0 [symbolic = %T.loc8_15.1 (constants.%T)]
// CHECK:STDOUT:   %Box.loc8_31.1: type = class_type @Box, @Box(%T.loc8_15.1) [symbolic = %Box.loc8_31.1 (constants.%Box)]
// CHECK:STDOUT:   %.loc8_31.2: Core.Form = init_form %Box.loc8_31.1 [symbolic = %.loc8_31.2 (constants.%.f3a)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Box.loc8_31.1 [symbolic = %pattern_type (constants.%pattern_type.91f)]
// CHECK:STDOUT:   %return.param_patt.loc8_31.2: @F.%pattern_type (%pattern_type.91f) = out_param_pattern [symbolic = %return.param_patt.loc8_31.2 (constants.%return.param_patt)]
// CHECK:STDOUT:   %return.patt.loc8_23.2: @F.%pattern_type (%pattern_type.91f) = return_slot_pattern %return.param_patt.loc8_31.2, %Box.loc8_31.1 [symbolic = %return.patt.loc8_23.2 (constants.%return.patt)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %Box.loc8_31.1 [symbolic = %require_complete (constants.%require_complete)]
// CHECK:STDOUT:   %Box.Empty.type: type = fn_type @Box.Empty, @Box(%T.loc8_15.1) [symbolic = %Box.Empty.type (constants.%Box.Empty.type)]
// CHECK:STDOUT:   %Box.Empty: @F.%Box.Empty.type (%Box.Empty.type) = struct_value () [symbolic = %Box.Empty (constants.%Box.Empty)]
// CHECK:STDOUT:   %Box.Empty.specific_fn.loc8_42.2: <specific function> = specific_function %Box.Empty, @Box.Empty(%T.loc8_15.1) [symbolic = %Box.Empty.specific_fn.loc8_42.2 (constants.%Box.Empty.specific_fn)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() -> out %return.param: @F.%Box.loc8_31.1 (%Box) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %.loc8_42: @F.%Box.Empty.type (%Box.Empty.type) = specific_constant @Box.%Box.Empty.decl, @Box(constants.%T) [symbolic = %Box.Empty (constants.%Box.Empty)]
// CHECK:STDOUT:     %Empty.ref: @F.%Box.Empty.type (%Box.Empty.type) = name_ref Empty, %.loc8_42 [symbolic = %Box.Empty (constants.%Box.Empty)]
// CHECK:STDOUT:     %Box.Empty.specific_fn.loc8_42.1: <specific function> = specific_function %Empty.ref, @Box.Empty(constants.%T) [symbolic = %Box.Empty.specific_fn.loc8_42.2 (constants.%Box.Empty.specific_fn)]
// CHECK:STDOUT:     %.loc8_31.1: ref @F.%Box.loc8_31.1 (%Box) = splice_block %return.param {}
// CHECK:STDOUT:     %Box.Empty.call: init @F.%Box.loc8_31.1 (%Box) to %.loc8_31.1 = call %Box.Empty.specific_fn.loc8_42.1()
// CHECK:STDOUT:     return %Box.Empty.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T) {
// CHECK:STDOUT:   %T.patt.loc8_15.2 => constants.%T.patt
// CHECK:STDOUT:   %T.loc8_15.1 => constants.%T
// CHECK:STDOUT:   %Box.loc8_31.1 => constants.%Box
// CHECK:STDOUT:   %.loc8_31.2 => constants.%.f3a
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.91f
// CHECK:STDOUT:   %return.param_patt.loc8_31.2 => constants.%return.param_patt
// CHECK:STDOUT:   %return.patt.loc8_23.2 => constants.%return.patt
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- parenthesized.carbon = $parenthesized
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Shape: type = class_type @Shape [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %Shape.val: %Shape = struct_value (%empty_tuple) [concrete]
// CHECK:STDOUT:   %.521: Core.Form = init_form %Shape [concrete]
// CHECK:STDOUT:   %pattern_type.6e5: type = pattern_type %Shape [concrete]
// CHECK:STDOUT:   %return.param_patt.14c: %pattern_type.6e5 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.634: %pattern_type.6e5 = return_slot_pattern %return.param_patt.14c, %Shape [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.2ae: type = fn_type @Copy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.5ce: %Copy.WithSelf.Op.type.2ae = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.579: <witness> = custom_witness (%Copy.WithSelf.Op.5ce), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.e0d: %Copy.type = facet_value %Shape, (%custom_witness.579) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.273: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.e0d) [concrete]
// CHECK:STDOUT:   %.b4c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.273, %Copy.facet.e0d [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.bound: <bound method> = bound_method %Shape.val, %Copy.WithSelf.Op.5ce [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.6e5 = out_param_pattern [concrete = constants.%return.param_patt.14c]
// CHECK:STDOUT:     %return.patt: %pattern_type.6e5 = return_slot_pattern %return.param_patt, %Shape.ref [concrete = constants.%return.patt.634]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Shape.ref: type = name_ref Shape, file.%Shape.decl [concrete = constants.%Shape]
// CHECK:STDOUT:     %.loc7_11.2: Core.Form = init_form %Shape.ref [concrete = constants.%.521]
// CHECK:STDOUT:     %return.param: ref %Shape = out_param call_param0
// CHECK:STDOUT:     %return: ref %Shape = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() -> out %return.param: %Shape {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Dot.ref: %Shape = name_ref Dot, @Shape.%Dot [concrete = constants.%Shape.val]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0: %.b4c = impl_witness_access constants.%custom_witness.579, element0 [concrete = constants.%Copy.WithSelf.Op.5ce]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %Dot.ref, %impl.elem0 [concrete = constants.%Copy.WithSelf.Op.bound]
// CHECK:STDOUT:   %.loc7_11.1: ref %Shape = splice_block %return.param {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call: init %Shape to %.loc7_11.1 = call %bound_method(%Dot.ref) [concrete = constants.%Shape.val]
// CHECK:STDOUT:   return %Copy.WithSelf.Op.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
