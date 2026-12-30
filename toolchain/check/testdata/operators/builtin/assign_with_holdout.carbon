// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/builtin/assign_with_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/builtin/assign_with_holdout.carbon

// --- generic.carbon

library "[[@TEST_NAME]]";

fn AssignSame[T: Core.Assign](ref dst: T, src: T) {
  dst = src;
}

// --- symbolic_through_import.carbon

library "[[@TEST_NAME]]";

import library "generic";

fn ViaInt[N: Core.IntLiteral](ref a: Core.Int(N), b: Core.Int(N)) {
  //@dump-sem-ir-begin
  AssignSame(ref a, b);
  //@dump-sem-ir-end
}

fn ViaFloat[N: Core.IntLiteral](ref a: Core.Float(N), b: Core.Float(N)) {
  AssignSame(ref a, b);
}

fn ViaPointer[T: type](ref p: T*, q: T*) {
  AssignSame(ref p, q);
}

fn Use(ref n: i64, m: i64, ref x: f32, y: f32, ref p: bool*, q: bool*) {
  ViaInt(ref n, m);
  ViaFloat(ref x, y);
  ViaPointer(ref p, q);
}

// --- user_impl_beside_implicit_as.carbon

library "[[@TEST_NAME]]";

class Celsius {
  var degrees: i32;
}

impl Celsius as Core.ImplicitAs(i32) {
  fn Convert(self) -> i32 { return self.degrees; }
}

impl i32 as Core.AssignWith(Celsius) {
  fn Op(ref self, other: Celsius) { self = other.degrees + 1; }
}

fn F(ref n: i32, c: Celsius) {
  //@dump-sem-ir-begin
  n = c;
  //@dump-sem-ir-end
}

fn G[U: Core.ImplicitAs(i32)](ref n: i32, u: U) {
  //@dump-sem-ir-begin
  n = u;
  //@dump-sem-ir-end
}

fn H(ref n: i32, c: Celsius) {
  G(ref n, c);
}

// --- pointer_to_incomplete.carbon

library "[[@TEST_NAME]]";

class Fwd;

fn F(ref p: Fwd*, q: Fwd*) {
  //@dump-sem-ir-begin
  p = q;
  //@dump-sem-ir-end
}

// --- fail_error_operand.carbon

library "[[@TEST_NAME]]";

fn F(ref n: i32, ref p: i32*) {
  // CHECK:STDERR:        ╭─┤ fail_error_operand.carbon:[[@LINE+6]]:7
  // CHECK:STDERR: ->     │   n = Undeclared;
  // CHECK:STDERR:        ·       ━━━━━┳━━━━
  // CHECK:STDERR:        ·            ┗━━┫ error: name `Undeclared` not found [NameNotFound]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  n = Undeclared;
  // CHECK:STDERR:        ╭─┤ fail_error_operand.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   p = n;
  // CHECK:STDERR:        ·   ━━┳━━
  // CHECK:STDERR:        ·     ┗━━┫ error: cannot implicitly convert expression of type `i32` to `i32*`
  // CHECK:STDERR:        ·        ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  p = n;
}

// CHECK:STDOUT: --- symbolic_through_import.carbon = $symbolic_through_import
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %N.patt: %pattern_type.dc0 = symbolic_binding_pattern N, 0 [symbolic]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Int: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %pattern_type.a03: type = pattern_type %Int [symbolic]
// CHECK:STDOUT:   %a.param_patt.600: %pattern_type.a03 = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.096: %pattern_type.a03 = wrapper_binding_pattern a, %a.param_patt.600 [symbolic]
// CHECK:STDOUT:   %b.param_patt.780: %pattern_type.a03 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.5ba: %pattern_type.a03 = wrapper_binding_pattern b, %b.param_patt.780 [symbolic]
// CHECK:STDOUT:   %AssignSame.type: type = fn_type @AssignSame [concrete]
// CHECK:STDOUT:   %AssignSame: %AssignSame.type = struct_value () [concrete]
// CHECK:STDOUT:   %Assign.type: type = facet_type <@Assign> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.dd9: <witness> = impl_witness imports.%AssignWith.impl_witness_table.b72, @Int.as.AssignWith.impl.749(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.b9a: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.749(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.924: %Int.as.AssignWith.impl.Op.type.b9a = struct_value () [symbolic]
// CHECK:STDOUT:   %Assign.facet.bc7: %Assign.type = facet_value %Int, (%AssignWith.impl_witness.dd9) [symbolic]
// CHECK:STDOUT:   %AssignSame.specific_fn.db5: <specific function> = specific_function %AssignSame, @AssignSame(%Assign.facet.bc7) [symbolic]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %complete_type.4a1: <witness> = complete_type_witness %i64.builtin [concrete]
// CHECK:STDOUT:   %a.param_patt.863: %pattern_type.c0e = ref_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.3aa: %pattern_type.c0e = wrapper_binding_pattern a, %a.param_patt.863 [concrete]
// CHECK:STDOUT:   %b.param_patt.716: %pattern_type.c0e = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.ecf: %pattern_type.c0e = wrapper_binding_pattern b, %b.param_patt.716 [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.569: <witness> = impl_witness imports.%AssignWith.impl_witness_table.b72, @Int.as.AssignWith.impl.749(%int_64) [concrete]
// CHECK:STDOUT:   %Assign.facet.3eb: %Assign.type = facet_value %i64, (%AssignWith.impl_witness.569) [concrete]
// CHECK:STDOUT:   %AssignSame.specific_fn.90d: <specific function> = specific_function %AssignSame, @AssignSame(%Assign.facet.3eb) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.AssignSame: %AssignSame.type = import_ref Main//generic, AssignSame, loaded [concrete = constants.%AssignSame]
// CHECK:STDOUT:   %Core.import_ref.f9c: @Int.as.AssignWith.impl.749.%Int.as.AssignWith.impl.Op.type (%Int.as.AssignWith.impl.Op.type.b9a) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.749.%Int.as.AssignWith.impl.Op (constants.%Int.as.AssignWith.impl.Op.924)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.b72 = impl_witness_table (%Core.import_ref.f9c), @Int.as.AssignWith.impl.749 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @ViaInt(%N.loc6_12.2: Core.IntLiteral) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %AssignWith.impl_witness: <witness> = impl_witness imports.%AssignWith.impl_witness_table.b72, @Int.as.AssignWith.impl.749(%N.loc6_12.1) [symbolic = %AssignWith.impl_witness (constants.%AssignWith.impl_witness.dd9)]
// CHECK:STDOUT:   %Assign.facet.loc8_22.5: %Assign.type = facet_value %Int.loc6_48.1, (%AssignWith.impl_witness) [symbolic = %Assign.facet.loc8_22.5 (constants.%Assign.facet.bc7)]
// CHECK:STDOUT:   %AssignSame.specific_fn.loc8_3.2: <specific function> = specific_function constants.%AssignSame, @AssignSame(%Assign.facet.loc8_22.5) [symbolic = %AssignSame.specific_fn.loc8_3.2 (constants.%AssignSame.specific_fn.db5)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: ref @ViaInt.%Int.loc6_48.1 (%Int), %b.param: @ViaInt.%Int.loc6_48.1 (%Int)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %AssignSame.ref: %AssignSame.type = name_ref AssignSame, imports.%Main.AssignSame [concrete = constants.%AssignSame]
// CHECK:STDOUT:     %a.ref: ref @ViaInt.%Int.loc6_48.1 (%Int) = name_ref a, %a
// CHECK:STDOUT:     %.loc8_14: @ViaInt.%Int.loc6_48.1 (%Int) = ref_tag %a.ref
// CHECK:STDOUT:     %b.ref: @ViaInt.%Int.loc6_48.1 (%Int) = name_ref b, %b
// CHECK:STDOUT:     %Assign.facet.loc8_22.1: %Assign.type = facet_value constants.%Int, (constants.%AssignWith.impl_witness.dd9) [symbolic = %Assign.facet.loc8_22.5 (constants.%Assign.facet.bc7)]
// CHECK:STDOUT:     %.loc8_22.1: %Assign.type = converted constants.%Int, %Assign.facet.loc8_22.1 [symbolic = %Assign.facet.loc8_22.5 (constants.%Assign.facet.bc7)]
// CHECK:STDOUT:     %Assign.facet.loc8_22.2: %Assign.type = facet_value constants.%Int, (constants.%AssignWith.impl_witness.dd9) [symbolic = %Assign.facet.loc8_22.5 (constants.%Assign.facet.bc7)]
// CHECK:STDOUT:     %.loc8_22.2: %Assign.type = converted constants.%Int, %Assign.facet.loc8_22.2 [symbolic = %Assign.facet.loc8_22.5 (constants.%Assign.facet.bc7)]
// CHECK:STDOUT:     %Assign.facet.loc8_22.3: %Assign.type = facet_value constants.%Int, (constants.%AssignWith.impl_witness.dd9) [symbolic = %Assign.facet.loc8_22.5 (constants.%Assign.facet.bc7)]
// CHECK:STDOUT:     %.loc8_22.3: %Assign.type = converted constants.%Int, %Assign.facet.loc8_22.3 [symbolic = %Assign.facet.loc8_22.5 (constants.%Assign.facet.bc7)]
// CHECK:STDOUT:     %Assign.facet.loc8_22.4: %Assign.type = facet_value constants.%Int, (constants.%AssignWith.impl_witness.dd9) [symbolic = %Assign.facet.loc8_22.5 (constants.%Assign.facet.bc7)]
// CHECK:STDOUT:     %.loc8_22.4: %Assign.type = converted constants.%Int, %Assign.facet.loc8_22.4 [symbolic = %Assign.facet.loc8_22.5 (constants.%Assign.facet.bc7)]
// CHECK:STDOUT:     %AssignSame.specific_fn.loc8_3.1: <specific function> = specific_function %AssignSame.ref, @AssignSame(constants.%Assign.facet.bc7) [symbolic = %AssignSame.specific_fn.loc8_3.2 (constants.%AssignSame.specific_fn.db5)]
// CHECK:STDOUT:     %AssignSame.call: init %empty_tuple.type = call %AssignSame.specific_fn.loc8_3.1(%a.ref, %b.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ViaInt(constants.%N) {
// CHECK:STDOUT:   %N.patt.loc6_12.2 => constants.%N.patt
// CHECK:STDOUT:   %N.loc6_12.1 => constants.%N
// CHECK:STDOUT:   %Int.loc6_48.1 => constants.%Int
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.a03
// CHECK:STDOUT:   %a.param_patt.loc6_36.2 => constants.%a.param_patt.600
// CHECK:STDOUT:   %a.patt.loc6_36.2 => constants.%a.patt.096
// CHECK:STDOUT:   %b.param_patt.loc6_52.2 => constants.%b.param_patt.780
// CHECK:STDOUT:   %b.patt.loc6_52.2 => constants.%b.patt.5ba
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ViaInt(constants.%int_64) {
// CHECK:STDOUT:   %N.patt.loc6_12.2 => constants.%N.patt
// CHECK:STDOUT:   %N.loc6_12.1 => constants.%int_64
// CHECK:STDOUT:   %Int.loc6_48.1 => constants.%i64
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.c0e
// CHECK:STDOUT:   %a.param_patt.loc6_36.2 => constants.%a.param_patt.863
// CHECK:STDOUT:   %a.patt.loc6_36.2 => constants.%a.patt.3aa
// CHECK:STDOUT:   %b.param_patt.loc6_52.2 => constants.%b.param_patt.716
// CHECK:STDOUT:   %b.patt.loc6_52.2 => constants.%b.patt.ecf
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.4a1
// CHECK:STDOUT:   %AssignWith.impl_witness => constants.%AssignWith.impl_witness.569
// CHECK:STDOUT:   %Assign.facet.loc8_22.5 => constants.%Assign.facet.3eb
// CHECK:STDOUT:   %AssignSame.specific_fn.loc8_3.2 => constants.%AssignSame.specific_fn.90d
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- user_impl_beside_implicit_as.carbon = $user_impl_beside_implicit_as
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Celsius: type = class_type @Celsius [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %struct_type.degrees: type = struct_type {.degrees: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.46c: <witness> = complete_type_witness %struct_type.degrees [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.084: <witness> = impl_witness @Celsius.as.ImplicitAs.impl.%ImplicitAs.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.aec: type = pattern_type %Celsius [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.133: %ImplicitAs.type.c90 = facet_value %Celsius, (%ImplicitAs.impl_witness.084) [concrete]
// CHECK:STDOUT:   %Other: type = symbolic_binding Other, 0 [symbolic]
// CHECK:STDOUT:   %AssignWith.type.5da: type = facet_type <@AssignWith, @AssignWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.96e: %AssignWith.type.5da = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %AssignWith.assoc_type.53a: type = assoc_entity_type @AssignWith, @AssignWith(%Other) [symbolic]
// CHECK:STDOUT:   %assoc0.263: %AssignWith.assoc_type.53a = assoc_entity element0, imports.%Core.Op.d70 [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.980: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%Other, %Self.96e) [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.430: %AssignWith.WithSelf.Op.type.980 = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.type.61f: type = facet_type <@AssignWith, @AssignWith(%Celsius)> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.b87: <witness> = impl_witness @i32.as.AssignWith.impl.%AssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %AssignWith.assoc_type.4ab: type = assoc_entity_type @AssignWith, @AssignWith(%Celsius) [concrete]
// CHECK:STDOUT:   %assoc0.108: %AssignWith.assoc_type.4ab = assoc_entity element0, imports.%Core.Op.d70 [concrete]
// CHECK:STDOUT:   %i32.as.AssignWith.impl.Op.type: type = fn_type @i32.as.AssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %i32.as.AssignWith.impl.Op: %i32.as.AssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %AssignWith.facet.169: %AssignWith.type.61f = facet_value %i32, (%AssignWith.impl_witness.b87) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.f70: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%Celsius, %AssignWith.facet.169) [concrete]
// CHECK:STDOUT:   %pattern_type.315: type = pattern_type %ImplicitAs.type.c90 [concrete]
// CHECK:STDOUT:   %.51c: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.f70, %AssignWith.facet.169 [concrete]
// CHECK:STDOUT:   %U.patt.ee7: %pattern_type.315 = symbolic_binding_pattern U, 0 [symbolic]
// CHECK:STDOUT:   %U.6ef: %ImplicitAs.type.c90 = symbolic_binding U, 0 [symbolic]
// CHECK:STDOUT:   %U.as_type.99b: type = facet_access_type %U.6ef [symbolic]
// CHECK:STDOUT:   %pattern_type.b84: type = pattern_type %U.as_type.99b [symbolic]
// CHECK:STDOUT:   %u.param_patt.0cb: %pattern_type.b84 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %u.patt.237: %pattern_type.b84 = wrapper_binding_pattern u, %u.param_patt.0cb [symbolic]
// CHECK:STDOUT:   %AssignWith.type.6ba: type = facet_type <@AssignWith, @AssignWith(%U.as_type.99b)> [symbolic]
// CHECK:STDOUT:   %AssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %i32, @AssignWith, @AssignWith(%U.as_type.99b) [symbolic]
// CHECK:STDOUT:   %AssignWith.assoc_type.457: type = assoc_entity_type @AssignWith, @AssignWith(%U.as_type.99b) [symbolic]
// CHECK:STDOUT:   %assoc0.8ae: %AssignWith.assoc_type.457 = assoc_entity element0, imports.%Core.Op.d70 [symbolic]
// CHECK:STDOUT:   %require_complete.b58: <witness> = require_complete_type %AssignWith.type.6ba [symbolic]
// CHECK:STDOUT:   %AssignWith.facet.4ae: %AssignWith.type.6ba = facet_value %i32, (%AssignWith.lookup_impl_witness) [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.ba3: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%U.as_type.99b, %AssignWith.facet.4ae) [symbolic]
// CHECK:STDOUT:   %.d66: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.ba3, %AssignWith.facet.4ae [symbolic]
// CHECK:STDOUT:   %impl.elem0.5d6: %.d66 = impl_witness_access %AssignWith.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.39f: <specific function> = specific_impl_function %impl.elem0.5d6, @AssignWith.WithSelf.Op(%U.as_type.99b, %AssignWith.facet.4ae) [symbolic]
// CHECK:STDOUT:   %u.param_patt.07a: %pattern_type.aec = value_param_pattern [concrete]
// CHECK:STDOUT:   %u.patt.b45: %pattern_type.aec = wrapper_binding_pattern u, %u.param_patt.07a [concrete]
// CHECK:STDOUT:   %complete_type.ab8: <witness> = complete_type_witness %AssignWith.type.61f [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.852: @AssignWith.WithSelf.%AssignWith.assoc_type (%AssignWith.assoc_type.53a) = import_ref Core//prelude/operators/assign, loc{{\d+_\d+}}, loaded [symbolic = @AssignWith.WithSelf.%assoc0 (constants.%assoc0.263)]
// CHECK:STDOUT:   %Core.Op.d70: @AssignWith.WithSelf.%AssignWith.WithSelf.Op.type (%AssignWith.WithSelf.Op.type.980) = import_ref Core//prelude/operators/assign, Op, loaded [symbolic = @AssignWith.WithSelf.%AssignWith.WithSelf.Op (constants.%AssignWith.WithSelf.Op.430)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%n.param: ref %i32, %c.param: %Celsius) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %n.ref: ref %i32 = name_ref n, %n
// CHECK:STDOUT:   %c.ref: %Celsius = name_ref c, %c
// CHECK:STDOUT:   %impl.elem0: %.51c = impl_witness_access constants.%AssignWith.impl_witness.b87, element0 [concrete = constants.%i32.as.AssignWith.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %n.ref, %impl.elem0
// CHECK:STDOUT:   %i32.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method(%n.ref, %c.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @G(%U.loc22_7.2: %ImplicitAs.type.c90) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %AssignWith.type.loc24_5.2: type = facet_type <@AssignWith, @AssignWith(%U.as_type.loc22_46.1)> [symbolic = %AssignWith.type.loc24_5.2 (constants.%AssignWith.type.6ba)]
// CHECK:STDOUT:   %require_complete.loc24: <witness> = require_complete_type %AssignWith.type.loc24_5.2 [symbolic = %require_complete.loc24 (constants.%require_complete.b58)]
// CHECK:STDOUT:   %AssignWith.assoc_type: type = assoc_entity_type @AssignWith, @AssignWith(%U.as_type.loc22_46.1) [symbolic = %AssignWith.assoc_type (constants.%AssignWith.assoc_type.457)]
// CHECK:STDOUT:   %assoc0: @G.%AssignWith.assoc_type (%AssignWith.assoc_type.457) = assoc_entity element0, imports.%Core.Op.d70 [symbolic = %assoc0 (constants.%assoc0.8ae)]
// CHECK:STDOUT:   %AssignWith.lookup_impl_witness: <witness> = lookup_impl_witness constants.%i32, @AssignWith, @AssignWith(%U.as_type.loc22_46.1) [symbolic = %AssignWith.lookup_impl_witness (constants.%AssignWith.lookup_impl_witness)]
// CHECK:STDOUT:   %AssignWith.facet: @G.%AssignWith.type.loc24_5.2 (%AssignWith.type.6ba) = facet_value constants.%i32, (%AssignWith.lookup_impl_witness) [symbolic = %AssignWith.facet (constants.%AssignWith.facet.4ae)]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%U.as_type.loc22_46.1, %AssignWith.facet) [symbolic = %AssignWith.WithSelf.Op.type (constants.%AssignWith.WithSelf.Op.type.ba3)]
// CHECK:STDOUT:   %.loc24_5.2: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type, %AssignWith.facet [symbolic = %.loc24_5.2 (constants.%.d66)]
// CHECK:STDOUT:   %impl.elem0.loc24_5.2: @G.%.loc24_5.2 (%.d66) = impl_witness_access %AssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc24_5.2 (constants.%impl.elem0.5d6)]
// CHECK:STDOUT:   %specific_impl_fn.loc24_5.2: <specific function> = specific_impl_function %impl.elem0.loc24_5.2, @AssignWith.WithSelf.Op(%U.as_type.loc22_46.1, %AssignWith.facet) [symbolic = %specific_impl_fn.loc24_5.2 (constants.%specific_impl_fn.39f)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%n.param: ref %i32, %u.param: @G.%U.as_type.loc22_46.1 (%U.as_type.99b)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %n.ref: ref %i32 = name_ref n, %n
// CHECK:STDOUT:     %u.ref: @G.%U.as_type.loc22_46.1 (%U.as_type.99b) = name_ref u, %u
// CHECK:STDOUT:     %AssignWith.type.loc24_5.1: type = facet_type <@AssignWith, @AssignWith(constants.%U.as_type.99b)> [symbolic = %AssignWith.type.loc24_5.2 (constants.%AssignWith.type.6ba)]
// CHECK:STDOUT:     %.loc24_5.1: @G.%AssignWith.assoc_type (%AssignWith.assoc_type.457) = specific_constant imports.%Core.import_ref.852, @AssignWith.WithSelf(constants.%U.as_type.99b, constants.%Self.96e) [symbolic = %assoc0 (constants.%assoc0.8ae)]
// CHECK:STDOUT:     %Op.ref: @G.%AssignWith.assoc_type (%AssignWith.assoc_type.457) = name_ref Op, %.loc24_5.1 [symbolic = %assoc0 (constants.%assoc0.8ae)]
// CHECK:STDOUT:     %impl.elem0.loc24_5.1: @G.%.loc24_5.2 (%.d66) = impl_witness_access constants.%AssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc24_5.2 (constants.%impl.elem0.5d6)]
// CHECK:STDOUT:     %bound_method.loc24_5.1: <bound method> = bound_method %n.ref, %impl.elem0.loc24_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc24_5.1: <specific function> = specific_impl_function %impl.elem0.loc24_5.1, @AssignWith.WithSelf.Op(constants.%U.as_type.99b, constants.%AssignWith.facet.4ae) [symbolic = %specific_impl_fn.loc24_5.2 (constants.%specific_impl_fn.39f)]
// CHECK:STDOUT:     %bound_method.loc24_5.2: <bound method> = bound_method %n.ref, %specific_impl_fn.loc24_5.1
// CHECK:STDOUT:     %AssignWith.WithSelf.Op.call: init %empty_tuple.type = call %bound_method.loc24_5.2(%n.ref, %u.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @G(constants.%U.6ef) {
// CHECK:STDOUT:   %U.patt.loc22_7.2 => constants.%U.patt.ee7
// CHECK:STDOUT:   %U.loc22_7.1 => constants.%U.6ef
// CHECK:STDOUT:   %U.as_type.loc22_46.1 => constants.%U.as_type.99b
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.b84
// CHECK:STDOUT:   %u.param_patt.loc22_44.2 => constants.%u.param_patt.0cb
// CHECK:STDOUT:   %u.patt.loc22_44.2 => constants.%u.patt.237
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @G(constants.%ImplicitAs.facet.133) {
// CHECK:STDOUT:   %U.patt.loc22_7.2 => constants.%U.patt.ee7
// CHECK:STDOUT:   %U.loc22_7.1 => constants.%ImplicitAs.facet.133
// CHECK:STDOUT:   %U.as_type.loc22_46.1 => constants.%Celsius
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.aec
// CHECK:STDOUT:   %u.param_patt.loc22_44.2 => constants.%u.param_patt.07a
// CHECK:STDOUT:   %u.patt.loc22_44.2 => constants.%u.patt.b45
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc22 => constants.%complete_type.46c
// CHECK:STDOUT:   %AssignWith.type.loc24_5.2 => constants.%AssignWith.type.61f
// CHECK:STDOUT:   %require_complete.loc24 => constants.%complete_type.ab8
// CHECK:STDOUT:   %AssignWith.assoc_type => constants.%AssignWith.assoc_type.4ab
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.108
// CHECK:STDOUT:   %AssignWith.lookup_impl_witness => constants.%AssignWith.impl_witness.b87
// CHECK:STDOUT:   %AssignWith.facet => constants.%AssignWith.facet.169
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type => constants.%AssignWith.WithSelf.Op.type.f70
// CHECK:STDOUT:   %.loc24_5.2 => constants.%.51c
// CHECK:STDOUT:   %impl.elem0.loc24_5.2 => constants.%i32.as.AssignWith.impl.Op
// CHECK:STDOUT:   %specific_impl_fn.loc24_5.2 => constants.%i32.as.AssignWith.impl.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- pointer_to_incomplete.carbon = $pointer_to_incomplete
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Fwd: type = class_type @Fwd [concrete]
// CHECK:STDOUT:   %ptr.091: type = ptr_type %Fwd [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %AssignWith.type.a34: type = facet_type <@AssignWith, @AssignWith(%ptr.091)> [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.as.AssignWith.impl.Op.type.973: type = fn_type @ptr.as.AssignWith.impl.Op.1, @ptr.as.AssignWith.impl.d1b(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ptr.as.AssignWith.impl.Op.87c: %ptr.as.AssignWith.impl.Op.type.973 = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.impl_witness.fa4: <witness> = impl_witness imports.%AssignWith.impl_witness_table.291, @ptr.as.AssignWith.impl.d1b(%Fwd) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.3bc: %AssignWith.type.a34 = facet_value %ptr.091, (%AssignWith.impl_witness.fa4) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.6c8: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%ptr.091, %AssignWith.facet.3bc) [concrete]
// CHECK:STDOUT:   %.a19: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.6c8, %AssignWith.facet.3bc [concrete]
// CHECK:STDOUT:   %ptr.as.AssignWith.impl.Op.type.d05: type = fn_type @ptr.as.AssignWith.impl.Op.1, @ptr.as.AssignWith.impl.d1b(%Fwd) [concrete]
// CHECK:STDOUT:   %ptr.as.AssignWith.impl.Op.905: %ptr.as.AssignWith.impl.Op.type.d05 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.AssignWith.impl.Op.specific_fn.3e6: <specific function> = specific_function %ptr.as.AssignWith.impl.Op.905, @ptr.as.AssignWith.impl.Op.1(%Fwd) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.9ee: @ptr.as.AssignWith.impl.d1b.%ptr.as.AssignWith.impl.Op.type (%ptr.as.AssignWith.impl.Op.type.973) = import_ref Core//prelude/operators/assign, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.AssignWith.impl.d1b.%ptr.as.AssignWith.impl.Op (constants.%ptr.as.AssignWith.impl.Op.87c)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.291 = impl_witness_table (%Core.import_ref.9ee), @ptr.as.AssignWith.impl.d1b [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%p.param: ref %ptr.091, %q.param: %ptr.091) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: ref %ptr.091 = name_ref p, %p
// CHECK:STDOUT:   %q.ref: %ptr.091 = name_ref q, %q
// CHECK:STDOUT:   %impl.elem0: %.a19 = impl_witness_access constants.%AssignWith.impl_witness.fa4, element0 [concrete = constants.%ptr.as.AssignWith.impl.Op.905]
// CHECK:STDOUT:   %bound_method.loc8_5.1: <bound method> = bound_method %p.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @ptr.as.AssignWith.impl.Op.1(constants.%Fwd) [concrete = constants.%ptr.as.AssignWith.impl.Op.specific_fn.3e6]
// CHECK:STDOUT:   %bound_method.loc8_5.2: <bound method> = bound_method %p.ref, %specific_fn
// CHECK:STDOUT:   %ptr.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc8_5.2(%p.ref, %q.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc8(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
