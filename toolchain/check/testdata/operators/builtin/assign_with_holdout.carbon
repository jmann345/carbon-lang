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
// CHECK:STDOUT:   %pattern_type.551: type = pattern_type %Int [symbolic]
// CHECK:STDOUT:   %a.param_patt.d8f: %pattern_type.551 = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt.c8c: %pattern_type.551 = wrapper_binding_pattern a, %a.param_patt.d8f [symbolic]
// CHECK:STDOUT:   %b.param_patt.62a: %pattern_type.551 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %b.patt.f5c: %pattern_type.551 = wrapper_binding_pattern b, %b.param_patt.62a [symbolic]
// CHECK:STDOUT:   %AssignSame.type: type = fn_type @AssignSame [concrete]
// CHECK:STDOUT:   %AssignSame: %AssignSame.type = struct_value () [concrete]
// CHECK:STDOUT:   %Assign.type: type = facet_type <@Assign> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.f45: <witness> = impl_witness imports.%AssignWith.impl_witness_table.db3, @Int.as.AssignWith.impl.7b7(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.a8b: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.7b7(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.4bb: %Int.as.AssignWith.impl.Op.type.a8b = struct_value () [symbolic]
// CHECK:STDOUT:   %Assign.facet.f6d: %Assign.type = facet_value %Int, (%AssignWith.impl_witness.f45) [symbolic]
// CHECK:STDOUT:   %AssignSame.specific_fn.51c: <specific function> = specific_function %AssignSame, @AssignSame(%Assign.facet.f6d) [symbolic]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %complete_type.4a1: <witness> = complete_type_witness %i64.builtin [concrete]
// CHECK:STDOUT:   %a.param_patt.863: %pattern_type.c0e = ref_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.3aa: %pattern_type.c0e = wrapper_binding_pattern a, %a.param_patt.863 [concrete]
// CHECK:STDOUT:   %b.param_patt.716: %pattern_type.c0e = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.ecf: %pattern_type.c0e = wrapper_binding_pattern b, %b.param_patt.716 [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.f82: <witness> = impl_witness imports.%AssignWith.impl_witness_table.db3, @Int.as.AssignWith.impl.7b7(%int_64) [concrete]
// CHECK:STDOUT:   %Assign.facet.241: %Assign.type = facet_value %i64, (%AssignWith.impl_witness.f82) [concrete]
// CHECK:STDOUT:   %AssignSame.specific_fn.6f7: <specific function> = specific_function %AssignSame, @AssignSame(%Assign.facet.241) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.AssignSame: %AssignSame.type = import_ref Main//generic, AssignSame, loaded [concrete = constants.%AssignSame]
// CHECK:STDOUT:   %Core.import_ref.a17: @Int.as.AssignWith.impl.7b7.%Int.as.AssignWith.impl.Op.type (%Int.as.AssignWith.impl.Op.type.a8b) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.7b7.%Int.as.AssignWith.impl.Op (constants.%Int.as.AssignWith.impl.Op.4bb)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.db3 = impl_witness_table (%Core.import_ref.a17), @Int.as.AssignWith.impl.7b7 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @ViaInt(%N.loc6_12.2: Core.IntLiteral) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %AssignWith.impl_witness: <witness> = impl_witness imports.%AssignWith.impl_witness_table.db3, @Int.as.AssignWith.impl.7b7(%N.loc6_12.1) [symbolic = %AssignWith.impl_witness (constants.%AssignWith.impl_witness.f45)]
// CHECK:STDOUT:   %Assign.facet.loc8_22.5: %Assign.type = facet_value %Int.loc6_48.1, (%AssignWith.impl_witness) [symbolic = %Assign.facet.loc8_22.5 (constants.%Assign.facet.f6d)]
// CHECK:STDOUT:   %AssignSame.specific_fn.loc8_3.2: <specific function> = specific_function constants.%AssignSame, @AssignSame(%Assign.facet.loc8_22.5) [symbolic = %AssignSame.specific_fn.loc8_3.2 (constants.%AssignSame.specific_fn.51c)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: ref @ViaInt.%Int.loc6_48.1 (%Int), %b.param: @ViaInt.%Int.loc6_48.1 (%Int)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %AssignSame.ref: %AssignSame.type = name_ref AssignSame, imports.%Main.AssignSame [concrete = constants.%AssignSame]
// CHECK:STDOUT:     %a.ref: ref @ViaInt.%Int.loc6_48.1 (%Int) = name_ref a, %a
// CHECK:STDOUT:     %.loc8_14: @ViaInt.%Int.loc6_48.1 (%Int) = ref_tag %a.ref
// CHECK:STDOUT:     %b.ref: @ViaInt.%Int.loc6_48.1 (%Int) = name_ref b, %b
// CHECK:STDOUT:     %Assign.facet.loc8_22.1: %Assign.type = facet_value constants.%Int, (constants.%AssignWith.impl_witness.f45) [symbolic = %Assign.facet.loc8_22.5 (constants.%Assign.facet.f6d)]
// CHECK:STDOUT:     %.loc8_22.1: %Assign.type = converted constants.%Int, %Assign.facet.loc8_22.1 [symbolic = %Assign.facet.loc8_22.5 (constants.%Assign.facet.f6d)]
// CHECK:STDOUT:     %Assign.facet.loc8_22.2: %Assign.type = facet_value constants.%Int, (constants.%AssignWith.impl_witness.f45) [symbolic = %Assign.facet.loc8_22.5 (constants.%Assign.facet.f6d)]
// CHECK:STDOUT:     %.loc8_22.2: %Assign.type = converted constants.%Int, %Assign.facet.loc8_22.2 [symbolic = %Assign.facet.loc8_22.5 (constants.%Assign.facet.f6d)]
// CHECK:STDOUT:     %Assign.facet.loc8_22.3: %Assign.type = facet_value constants.%Int, (constants.%AssignWith.impl_witness.f45) [symbolic = %Assign.facet.loc8_22.5 (constants.%Assign.facet.f6d)]
// CHECK:STDOUT:     %.loc8_22.3: %Assign.type = converted constants.%Int, %Assign.facet.loc8_22.3 [symbolic = %Assign.facet.loc8_22.5 (constants.%Assign.facet.f6d)]
// CHECK:STDOUT:     %Assign.facet.loc8_22.4: %Assign.type = facet_value constants.%Int, (constants.%AssignWith.impl_witness.f45) [symbolic = %Assign.facet.loc8_22.5 (constants.%Assign.facet.f6d)]
// CHECK:STDOUT:     %.loc8_22.4: %Assign.type = converted constants.%Int, %Assign.facet.loc8_22.4 [symbolic = %Assign.facet.loc8_22.5 (constants.%Assign.facet.f6d)]
// CHECK:STDOUT:     %AssignSame.specific_fn.loc8_3.1: <specific function> = specific_function %AssignSame.ref, @AssignSame(constants.%Assign.facet.f6d) [symbolic = %AssignSame.specific_fn.loc8_3.2 (constants.%AssignSame.specific_fn.51c)]
// CHECK:STDOUT:     %AssignSame.call: init %empty_tuple.type = call %AssignSame.specific_fn.loc8_3.1(%a.ref, %b.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @ViaInt(constants.%N) {
// CHECK:STDOUT:   %N.patt.loc6_12.2 => constants.%N.patt
// CHECK:STDOUT:   %N.loc6_12.1 => constants.%N
// CHECK:STDOUT:   %Int.loc6_48.1 => constants.%Int
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.551
// CHECK:STDOUT:   %a.param_patt.loc6_36.2 => constants.%a.param_patt.d8f
// CHECK:STDOUT:   %a.patt.loc6_36.2 => constants.%a.patt.c8c
// CHECK:STDOUT:   %b.param_patt.loc6_52.2 => constants.%b.param_patt.62a
// CHECK:STDOUT:   %b.patt.loc6_52.2 => constants.%b.patt.f5c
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
// CHECK:STDOUT:   %AssignWith.impl_witness => constants.%AssignWith.impl_witness.f82
// CHECK:STDOUT:   %Assign.facet.loc8_22.5 => constants.%Assign.facet.241
// CHECK:STDOUT:   %AssignSame.specific_fn.loc8_3.2 => constants.%AssignSame.specific_fn.6f7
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
// CHECK:STDOUT:   %AssignWith.type.034: type = facet_type <@AssignWith, @AssignWith(%Other)> [symbolic]
// CHECK:STDOUT:   %Self.f1e: %AssignWith.type.034 = symbolic_binding Self, 1 [symbolic]
// CHECK:STDOUT:   %AssignWith.assoc_type.e61: type = assoc_entity_type @AssignWith, @AssignWith(%Other) [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.a83: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%Other, %Self.f1e) [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.743: %AssignWith.WithSelf.Op.type.a83 = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.type.61f: type = facet_type <@AssignWith, @AssignWith(%Celsius)> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.b87: <witness> = impl_witness @i32.as.AssignWith.impl.%AssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %AssignWith.assoc_type.4ab: type = assoc_entity_type @AssignWith, @AssignWith(%Celsius) [concrete]
// CHECK:STDOUT:   %assoc0.820: %AssignWith.assoc_type.4ab = assoc_entity element0, imports.%Core.import_ref.828 [concrete]
// CHECK:STDOUT:   %i32.as.AssignWith.impl.Op.type: type = fn_type @i32.as.AssignWith.impl.Op [concrete]
// CHECK:STDOUT:   %i32.as.AssignWith.impl.Op: %i32.as.AssignWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %AssignWith.facet.169: %AssignWith.type.61f = facet_value %i32, (%AssignWith.impl_witness.b87) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.a96: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%Celsius, %AssignWith.facet.169) [concrete]
// CHECK:STDOUT:   %pattern_type.315: type = pattern_type %ImplicitAs.type.c90 [concrete]
// CHECK:STDOUT:   %assoc0.18e: %AssignWith.assoc_type.e61 = assoc_entity element0, imports.%Core.import_ref.1f8 [symbolic]
// CHECK:STDOUT:   %.a1e: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.a96, %AssignWith.facet.169 [concrete]
// CHECK:STDOUT:   %U.patt.562: %pattern_type.315 = symbolic_binding_pattern U, 0 [symbolic]
// CHECK:STDOUT:   %U.28e: %ImplicitAs.type.c90 = symbolic_binding U, 0 [symbolic]
// CHECK:STDOUT:   %U.as_type.0ac: type = facet_access_type %U.28e [symbolic]
// CHECK:STDOUT:   %pattern_type.1ce: type = pattern_type %U.as_type.0ac [symbolic]
// CHECK:STDOUT:   %u.param_patt.de2: %pattern_type.1ce = value_param_pattern [symbolic]
// CHECK:STDOUT:   %u.patt.b34: %pattern_type.1ce = wrapper_binding_pattern u, %u.param_patt.de2 [symbolic]
// CHECK:STDOUT:   %AssignWith.type.70b: type = facet_type <@AssignWith, @AssignWith(%U.as_type.0ac)> [symbolic]
// CHECK:STDOUT:   %AssignWith.lookup_impl_witness: <witness> = lookup_impl_witness %i32, @AssignWith, @AssignWith(%U.as_type.0ac) [symbolic]
// CHECK:STDOUT:   %AssignWith.assoc_type.feb: type = assoc_entity_type @AssignWith, @AssignWith(%U.as_type.0ac) [symbolic]
// CHECK:STDOUT:   %assoc0.281: %AssignWith.assoc_type.feb = assoc_entity element0, imports.%Core.import_ref.828 [symbolic]
// CHECK:STDOUT:   %require_complete.cbd: <witness> = require_complete_type %AssignWith.type.70b [symbolic]
// CHECK:STDOUT:   %AssignWith.facet.537: %AssignWith.type.70b = facet_value %i32, (%AssignWith.lookup_impl_witness) [symbolic]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.81c: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%U.as_type.0ac, %AssignWith.facet.537) [symbolic]
// CHECK:STDOUT:   %.907: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.81c, %AssignWith.facet.537 [symbolic]
// CHECK:STDOUT:   %impl.elem0.724: %.907 = impl_witness_access %AssignWith.lookup_impl_witness, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.8ac: <specific function> = specific_impl_function %impl.elem0.724, @AssignWith.WithSelf.Op(%U.as_type.0ac, %AssignWith.facet.537) [symbolic]
// CHECK:STDOUT:   %u.param_patt.07a: %pattern_type.aec = value_param_pattern [concrete]
// CHECK:STDOUT:   %u.patt.b45: %pattern_type.aec = wrapper_binding_pattern u, %u.param_patt.07a [concrete]
// CHECK:STDOUT:   %complete_type.ab8: <witness> = complete_type_witness %AssignWith.type.61f [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.7c8: @AssignWith.WithSelf.%AssignWith.assoc_type (%AssignWith.assoc_type.e61) = import_ref Core//prelude/operators/assign, loc{{\d+_\d+}}, loaded [symbolic = @AssignWith.WithSelf.%assoc0 (constants.%assoc0.18e)]
// CHECK:STDOUT:   %Core.import_ref.828: @AssignWith.WithSelf.%AssignWith.WithSelf.Op.type (%AssignWith.WithSelf.Op.type.a83) = import_ref Core//prelude/operators/assign, loc{{\d+_\d+}}, loaded [symbolic = @AssignWith.WithSelf.%AssignWith.WithSelf.Op (constants.%AssignWith.WithSelf.Op.743)]
// CHECK:STDOUT:   %Core.import_ref.1f8 = import_ref Core//prelude/operators/assign, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%n.param: ref %i32, %c.param: %Celsius) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %n.ref: ref %i32 = name_ref n, %n
// CHECK:STDOUT:   %c.ref: %Celsius = name_ref c, %c
// CHECK:STDOUT:   %impl.elem0: %.a1e = impl_witness_access constants.%AssignWith.impl_witness.b87, element0 [concrete = constants.%i32.as.AssignWith.impl.Op]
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
// CHECK:STDOUT:   %AssignWith.type.loc24_5.2: type = facet_type <@AssignWith, @AssignWith(%U.as_type.loc22_46.1)> [symbolic = %AssignWith.type.loc24_5.2 (constants.%AssignWith.type.70b)]
// CHECK:STDOUT:   %require_complete.loc24: <witness> = require_complete_type %AssignWith.type.loc24_5.2 [symbolic = %require_complete.loc24 (constants.%require_complete.cbd)]
// CHECK:STDOUT:   %AssignWith.assoc_type: type = assoc_entity_type @AssignWith, @AssignWith(%U.as_type.loc22_46.1) [symbolic = %AssignWith.assoc_type (constants.%AssignWith.assoc_type.feb)]
// CHECK:STDOUT:   %assoc0: @G.%AssignWith.assoc_type (%AssignWith.assoc_type.feb) = assoc_entity element0, imports.%Core.import_ref.828 [symbolic = %assoc0 (constants.%assoc0.281)]
// CHECK:STDOUT:   %AssignWith.lookup_impl_witness: <witness> = lookup_impl_witness constants.%i32, @AssignWith, @AssignWith(%U.as_type.loc22_46.1) [symbolic = %AssignWith.lookup_impl_witness (constants.%AssignWith.lookup_impl_witness)]
// CHECK:STDOUT:   %AssignWith.facet: @G.%AssignWith.type.loc24_5.2 (%AssignWith.type.70b) = facet_value constants.%i32, (%AssignWith.lookup_impl_witness) [symbolic = %AssignWith.facet (constants.%AssignWith.facet.537)]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%U.as_type.loc22_46.1, %AssignWith.facet) [symbolic = %AssignWith.WithSelf.Op.type (constants.%AssignWith.WithSelf.Op.type.81c)]
// CHECK:STDOUT:   %.loc24_5.2: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type, %AssignWith.facet [symbolic = %.loc24_5.2 (constants.%.907)]
// CHECK:STDOUT:   %impl.elem0.loc24_5.2: @G.%.loc24_5.2 (%.907) = impl_witness_access %AssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc24_5.2 (constants.%impl.elem0.724)]
// CHECK:STDOUT:   %specific_impl_fn.loc24_5.2: <specific function> = specific_impl_function %impl.elem0.loc24_5.2, @AssignWith.WithSelf.Op(%U.as_type.loc22_46.1, %AssignWith.facet) [symbolic = %specific_impl_fn.loc24_5.2 (constants.%specific_impl_fn.8ac)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%n.param: ref %i32, %u.param: @G.%U.as_type.loc22_46.1 (%U.as_type.0ac)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %n.ref: ref %i32 = name_ref n, %n
// CHECK:STDOUT:     %u.ref: @G.%U.as_type.loc22_46.1 (%U.as_type.0ac) = name_ref u, %u
// CHECK:STDOUT:     %AssignWith.type.loc24_5.1: type = facet_type <@AssignWith, @AssignWith(constants.%U.as_type.0ac)> [symbolic = %AssignWith.type.loc24_5.2 (constants.%AssignWith.type.70b)]
// CHECK:STDOUT:     %.loc24_5.1: @G.%AssignWith.assoc_type (%AssignWith.assoc_type.feb) = specific_constant imports.%Core.import_ref.7c8, @AssignWith.WithSelf(constants.%U.as_type.0ac, constants.%Self.f1e) [symbolic = %assoc0 (constants.%assoc0.281)]
// CHECK:STDOUT:     %Op.ref: @G.%AssignWith.assoc_type (%AssignWith.assoc_type.feb) = name_ref Op, %.loc24_5.1 [symbolic = %assoc0 (constants.%assoc0.281)]
// CHECK:STDOUT:     %impl.elem0.loc24_5.1: @G.%.loc24_5.2 (%.907) = impl_witness_access constants.%AssignWith.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc24_5.2 (constants.%impl.elem0.724)]
// CHECK:STDOUT:     %bound_method.loc24_5.1: <bound method> = bound_method %n.ref, %impl.elem0.loc24_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc24_5.1: <specific function> = specific_impl_function %impl.elem0.loc24_5.1, @AssignWith.WithSelf.Op(constants.%U.as_type.0ac, constants.%AssignWith.facet.537) [symbolic = %specific_impl_fn.loc24_5.2 (constants.%specific_impl_fn.8ac)]
// CHECK:STDOUT:     %bound_method.loc24_5.2: <bound method> = bound_method %n.ref, %specific_impl_fn.loc24_5.1
// CHECK:STDOUT:     %AssignWith.WithSelf.Op.call: init %empty_tuple.type = call %bound_method.loc24_5.2(%n.ref, %u.ref)
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @G(constants.%U.28e) {
// CHECK:STDOUT:   %U.patt.loc22_7.2 => constants.%U.patt.562
// CHECK:STDOUT:   %U.loc22_7.1 => constants.%U.28e
// CHECK:STDOUT:   %U.as_type.loc22_46.1 => constants.%U.as_type.0ac
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.1ce
// CHECK:STDOUT:   %u.param_patt.loc22_44.2 => constants.%u.param_patt.de2
// CHECK:STDOUT:   %u.patt.loc22_44.2 => constants.%u.patt.b34
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @G(constants.%ImplicitAs.facet.133) {
// CHECK:STDOUT:   %U.patt.loc22_7.2 => constants.%U.patt.562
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
// CHECK:STDOUT:   %assoc0 => constants.%assoc0.820
// CHECK:STDOUT:   %AssignWith.lookup_impl_witness => constants.%AssignWith.impl_witness.b87
// CHECK:STDOUT:   %AssignWith.facet => constants.%AssignWith.facet.169
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type => constants.%AssignWith.WithSelf.Op.type.a96
// CHECK:STDOUT:   %.loc24_5.2 => constants.%.a1e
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
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.as.AssignWith.impl.Op.type.aa9: type = fn_type @ptr.as.AssignWith.impl.Op.1, @ptr.as.AssignWith.impl.540(%T) [symbolic]
// CHECK:STDOUT:   %ptr.as.AssignWith.impl.Op.3bc: %ptr.as.AssignWith.impl.Op.type.aa9 = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.impl_witness.322: <witness> = impl_witness imports.%AssignWith.impl_witness_table.a68, @ptr.as.AssignWith.impl.540(%Fwd) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.0ed: %AssignWith.type.a34 = facet_value %ptr.091, (%AssignWith.impl_witness.322) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.752: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%ptr.091, %AssignWith.facet.0ed) [concrete]
// CHECK:STDOUT:   %.00d: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.752, %AssignWith.facet.0ed [concrete]
// CHECK:STDOUT:   %ptr.as.AssignWith.impl.Op.type.cce: type = fn_type @ptr.as.AssignWith.impl.Op.1, @ptr.as.AssignWith.impl.540(%Fwd) [concrete]
// CHECK:STDOUT:   %ptr.as.AssignWith.impl.Op.e9a: %ptr.as.AssignWith.impl.Op.type.cce = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.AssignWith.impl.Op.specific_fn.42c: <specific function> = specific_function %ptr.as.AssignWith.impl.Op.e9a, @ptr.as.AssignWith.impl.Op.1(%Fwd) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.852: @ptr.as.AssignWith.impl.540.%ptr.as.AssignWith.impl.Op.type (%ptr.as.AssignWith.impl.Op.type.aa9) = import_ref Core//prelude/operators/assign, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.AssignWith.impl.540.%ptr.as.AssignWith.impl.Op (constants.%ptr.as.AssignWith.impl.Op.3bc)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.a68 = impl_witness_table (%Core.import_ref.852), @ptr.as.AssignWith.impl.540 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%p.param: ref %ptr.091, %q.param: %ptr.091) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: ref %ptr.091 = name_ref p, %p
// CHECK:STDOUT:   %q.ref: %ptr.091 = name_ref q, %q
// CHECK:STDOUT:   %impl.elem0: %.00d = impl_witness_access constants.%AssignWith.impl_witness.322, element0 [concrete = constants.%ptr.as.AssignWith.impl.Op.e9a]
// CHECK:STDOUT:   %bound_method.loc8_5.1: <bound method> = bound_method %p.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @ptr.as.AssignWith.impl.Op.1(constants.%Fwd) [concrete = constants.%ptr.as.AssignWith.impl.Op.specific_fn.42c]
// CHECK:STDOUT:   %bound_method.loc8_5.2: <bound method> = bound_method %p.ref, %specific_fn
// CHECK:STDOUT:   %ptr.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc8_5.2(%p.ref, %q.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
