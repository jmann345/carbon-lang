// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/match/var_alternative.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/match/var_alternative.carbon

// A `var`-wrapped alternative root in a `case` (the var-alternative lane,
// fork/w012/plan.md §1.1, decision R29a): the discriminant test through the
// alternative, then one payload-tuple-typed on-demand `VarStorage` in the
// arm's body block, bound elementwise. The arm records its ALTERNATIVE for
// exhaustiveness, never an irrefutable arm: a trailing `default` is not
// dead, and the arm alone is not exhaustive (fail_var_alternative.carbon).
// Payload-level `var` (`.Some(var n: i32)`) is the alternative-payload lane
// with on-demand storage for the element.

// --- root_var.carbon
library "[[@TEST_NAME]]";

choice OptInt {
  Some(x: i32),
  None
}

//@dump-sem-ir-begin
fn F(o: OptInt) -> i32 {
  match (o) {
    case var .Some(n: i32) => { n = n + 1; return n; }
    case .None => { return 0; }
  }
  return -1;
}
//@dump-sem-ir-end

// --- payload_var.carbon
library "[[@TEST_NAME]]";

choice OptInt {
  Some(x: i32),
  None
}

//@dump-sem-ir-begin
fn F(o: OptInt) -> i32 {
  match (o) {
    case .Some(var n: i32) => { n = n + 2; return n; }
    case .None => { return 0; }
  }
  return -1;
}
//@dump-sem-ir-end

// --- var_alternative_then_default.carbon
library "[[@TEST_NAME]]";

// The `default` is NOT dead: the arm covers `.Some` only.
choice OptInt {
  Some(x: i32),
  None
}

// CHECK:STDERR:        ╭─┤ var_alternative_then_default.carbon:[[@LINE+6]]:8
// CHECK:STDERR: ->     │ fn Use(n: i32) {}
// CHECK:STDERR:        ·        ━━━┳━━
// CHECK:STDERR:        ·           ┗━━┫ warning: binding `n` unused [UnusedBinding]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Use(n: i32) {}

//@dump-sem-ir-begin
fn F(o: OptInt) -> i32 {
  match (o) {
    case var .Some(n: i32) => { Use(n); }
    default => { return 0; }
  }
  return -1;
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- root_var.carbon = $root_var
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %OptInt: type = class_type @OptInt [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.ece: type = custom_layout_type {size=4, align=4, .Some@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %pattern_type.6e3: type = pattern_type %OptInt [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %To.586: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.bab: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.7d7, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.f70: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.bab) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.d2c: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.f70) [concrete]
// CHECK:STDOUT:   %.771: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.d2c, %ImplicitAs.facet.f70 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ba0: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264 [concrete]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %bound_method.86b: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %uninit: %.ece = uninitialized_value [concrete]
// CHECK:STDOUT:   %OptInt.val: %OptInt = struct_value (%int_1.5c2, %uninit) [concrete]
// CHECK:STDOUT:   %o.param_patt: %pattern_type.6e3 = value_param_pattern [concrete]
// CHECK:STDOUT:   %o.patt: %pattern_type.6e3 = wrapper_binding_pattern o, %o.param_patt [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = ref_binding_pattern n [concrete]
// CHECK:STDOUT:   %pattern_type.6e0: type = pattern_type %tuple.type.294 [concrete]
// CHECK:STDOUT:   %.8c5: %pattern_type.6e0 = tuple_pattern (%n.patt) [concrete]
// CHECK:STDOUT:   %.var_patt: %pattern_type.6e0 = var_pattern %.8c5 [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.002: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.65a: %UInt.as.EqWith.impl.Equal.type.002 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.356: <witness> = impl_witness imports.%EqWith.impl_witness_table.fe4, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.a57: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.356) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ed9: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.a57) [concrete]
// CHECK:STDOUT:   %.b6b: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ed9, %EqWith.facet.a57 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.9d7: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.310: %UInt.as.EqWith.impl.Equal.type.9d7 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.fd1: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.c9f: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.310, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.c5d: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
// CHECK:STDOUT:   %AddWith.type.4f7: type = facet_type <@AddWith, @AddWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %U.51d: %ImplicitAs.type.7163d0.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.029bbd.1: type = fn_type @Int.as.AddWith.impl.Op.2, @Int.as.AddWith.impl.3bc(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.c90407.1: %Int.as.AddWith.impl.Op.type.029bbd.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.029bbd.2: type = fn_type @Int.as.AddWith.impl.Op.3, @Int.as.AddWith.impl.3bc(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.c90407.2: %Int.as.AddWith.impl.Op.type.029bbd.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d40: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %AddWith.impl_witness.de3: <witness> = impl_witness imports.%AddWith.impl_witness_table.add, @Int.as.AddWith.impl.3bc(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %AddWith.facet.9d2: %AddWith.type.4f7 = facet_value %i32, (%AddWith.impl_witness.de3) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.e0a: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(Core.IntLiteral, %AddWith.facet.9d2) [concrete]
// CHECK:STDOUT:   %.e2d: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.e0a, %AddWith.facet.9d2 [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.333992.1: type = fn_type @Int.as.AddWith.impl.Op.3, @Int.as.AddWith.impl.3bc(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.cfeb39.1: %Int.as.AddWith.impl.Op.type.333992.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.333992.2: type = fn_type @Int.as.AddWith.impl.Op.2, @Int.as.AddWith.impl.3bc(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.cfeb39.2: %Int.as.AddWith.impl.Op.type.333992.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.9c7ea8.1: <specific function> = specific_function %Int.as.AddWith.impl.Op.cfeb39.2, @Int.as.AddWith.impl.Op.2(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.9c7ea8.2: <specific function> = specific_function %Int.as.AddWith.impl.Op.cfeb39.1, @Int.as.AddWith.impl.Op.3(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet.d40 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %AssignWith.type.496: type = facet_type <@AssignWith, @AssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.b9a: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.749(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.924: %Int.as.AssignWith.impl.Op.type.b9a = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.impl_witness.ffb: <witness> = impl_witness imports.%AssignWith.impl_witness_table.b72, @Int.as.AssignWith.impl.749(%int_32) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.b5c: %AssignWith.type.496 = facet_value %i32, (%AssignWith.impl_witness.ffb) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.4f8: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%i32, %AssignWith.facet.b5c) [concrete]
// CHECK:STDOUT:   %.f25: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.4f8, %AssignWith.facet.b5c [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.d69: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.749(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.bbf: %Int.as.AssignWith.impl.Op.type.d69 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.8e2: <specific function> = specific_function %Int.as.AssignWith.impl.Op.bbf, @Int.as.AssignWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.aad: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %bound_method.6e8: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.98b: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %Negate.type: type = facet_type <@Negate> [concrete]
// CHECK:STDOUT:   %Negate.impl_witness: <witness> = impl_witness imports.%Negate.impl_witness_table [concrete]
// CHECK:STDOUT:   %Negate.facet: %Negate.type = facet_value Core.IntLiteral, (%Negate.impl_witness) [concrete]
// CHECK:STDOUT:   %Negate.WithSelf.Op.type.43b: type = fn_type @Negate.WithSelf.Op, @Negate.WithSelf(%Negate.facet) [concrete]
// CHECK:STDOUT:   %.325: type = fn_type_with_self_type %Negate.WithSelf.Op.type.43b, %Negate.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.type: type = fn_type @Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op: %Core.IntLiteral.as.Negate.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %int_-1.638: Core.IntLiteral = int_value -1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.0c3: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.8ca: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_-1.782: %i32 = int_value -1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT:   %Core.import_ref.770450.2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.4ee: @Int.as.AddWith.impl.3bc.%Int.as.AddWith.impl.Op.type.2 (%Int.as.AddWith.impl.Op.type.029bbd.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.3bc.%Int.as.AddWith.impl.Op.2 (constants.%Int.as.AddWith.impl.Op.c90407.1)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.add = impl_witness_table (%Core.import_ref.770450.2, %Core.import_ref.4ee), @Int.as.AddWith.impl.3bc [concrete]
// CHECK:STDOUT:   %Core.Op.b91: @Int.as.AddWith.impl.3bc.%Int.as.AddWith.impl.Op.type.1 (%Int.as.AddWith.impl.Op.type.029bbd.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AddWith.impl.3bc.%Int.as.AddWith.impl.Op.1 (constants.%Int.as.AddWith.impl.Op.c90407.2)]
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.f9c: @Int.as.AssignWith.impl.749.%Int.as.AssignWith.impl.Op.type (%Int.as.AssignWith.impl.Op.type.b9a) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.749.%Int.as.AssignWith.impl.Op (constants.%Int.as.AssignWith.impl.Op.924)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.b72 = impl_witness_table (%Core.import_ref.f9c), @Int.as.AssignWith.impl.749 [concrete]
// CHECK:STDOUT:   %Core.import_ref.abd = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9009: %Core.IntLiteral.as.Negate.impl.Op.type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %Negate.impl_witness_table = impl_witness_table (%Core.import_ref.abd, %Core.import_ref.9009), @Core.IntLiteral.as.Negate.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %o.param_patt: %pattern_type.6e3 = value_param_pattern [concrete = constants.%o.param_patt]
// CHECK:STDOUT:     %o.patt: %pattern_type.6e3 = wrapper_binding_pattern o, %o.param_patt [concrete = constants.%o.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc9 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc9: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc9: Core.Form = init_form %i32.loc9 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %o.param: %OptInt = value_param call_param0
// CHECK:STDOUT:     %OptInt.ref: type = name_ref OptInt, file.%OptInt.decl [concrete = constants.%OptInt]
// CHECK:STDOUT:     %o: %OptInt = wrapper_binding o, %o.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%o.param: %OptInt) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %o.ref: %OptInt = name_ref o, %o
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = ref_binding_pattern n [concrete = constants.%n.patt]
// CHECK:STDOUT:     %.loc11_21: %pattern_type.6e0 = tuple_pattern (%n.patt) [concrete = constants.%.8c5]
// CHECK:STDOUT:     %.var_patt: %pattern_type.6e0 = var_pattern %.loc11_21 [concrete = constants.%.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc11: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc11_28.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc11_28.1: <bound method> = bound_method %int_0.loc11, %impl.elem0.loc11_28.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:   %specific_fn.loc11_28.1: <specific function> = specific_function %impl.elem0.loc11_28.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc11_28.2: <bound method> = bound_method %int_0.loc11, %specific_fn.loc11_28.1 [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_28: init %u1 = call %bound_method.loc11_28.2(%int_0.loc11) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc11_28.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_28 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc11_28.2: %u1 = converted %int_0.loc11, %.loc11_28.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc11_28.3: ref %u1 = class_element_access %o.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc11_28.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc11_28.3: <bound method> = bound_method %.loc11_28.2, %impl.elem0.loc11_28.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.fd1]
// CHECK:STDOUT:   %specific_fn.loc11_28.2: <specific function> = specific_function %impl.elem0.loc11_28.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc11_28.4: <bound method> = bound_method %.loc11_28.2, %specific_fn.loc11_28.2 [concrete = constants.%bound_method.c5d]
// CHECK:STDOUT:   %.loc11_28.4: %u1 = acquire_value %.loc11_28.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc11: init bool = call %bound_method.loc11_28.4(%.loc11_28.2, %.loc11_28.4)
// CHECK:STDOUT:   %.loc11_28.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc11
// CHECK:STDOUT:   %.loc11_28.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc11, %.loc11_28.5
// CHECK:STDOUT:   if %.loc11_28.6 br !match.case.then.loc11 else br !match.case.else.loc11
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc11:
// CHECK:STDOUT:   %.loc11_28.7: ref %.ece = class_element_access %o.ref, element1
// CHECK:STDOUT:   %.loc11_28.8: ref %tuple.type.294 = class_element_access %.loc11_28.7, element0
// CHECK:STDOUT:   %.var: ref %tuple.type.294 = var_storage %.var_patt
// CHECK:STDOUT:   %tuple.elem0.loc11_28: ref %i32 = tuple_access %.loc11_28.8, element0
// CHECK:STDOUT:   %.loc11_28.9: %i32 = acquire_value %tuple.elem0.loc11_28
// CHECK:STDOUT:   %impl.elem0.loc11_28.3: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc11_28.5: <bound method> = bound_method %.loc11_28.9, %impl.elem0.loc11_28.3
// CHECK:STDOUT:   %specific_fn.loc11_28.3: <specific function> = specific_function %impl.elem0.loc11_28.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc11_28.6: <bound method> = bound_method %.loc11_28.9, %specific_fn.loc11_28.3
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc11_28: init %i32 = call %bound_method.loc11_28.6(%.loc11_28.9)
// CHECK:STDOUT:   %.loc11_28.10: init %tuple.type.294 to %.var = tuple_init (%Int.as.Copy.impl.Op.call.loc11_28)
// CHECK:STDOUT:   %.loc11_10: init %tuple.type.294 = converted %.loc11_28.8, %.loc11_28.10
// CHECK:STDOUT:   assign %.var, %.loc11_10
// CHECK:STDOUT:   %tuple.elem0.loc11_10: ref %i32 = tuple_access %.var, element0
// CHECK:STDOUT:   %i32.loc11: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %n: ref %i32 = wrapper_binding n, %tuple.elem0.loc11_10
// CHECK:STDOUT:   %n.ref.loc11_33: ref %i32 = name_ref n, %n
// CHECK:STDOUT:   %n.ref.loc11_37: ref %i32 = name_ref n, %n
// CHECK:STDOUT:   %int_1.loc11: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1.loc11: %.e2d = impl_witness_access constants.%AddWith.impl_witness.de3, element1 [concrete = constants.%Int.as.AddWith.impl.Op.cfeb39.2]
// CHECK:STDOUT:   %bound_method.loc11_39.1: <bound method> = bound_method %n.ref.loc11_37, %impl.elem1.loc11
// CHECK:STDOUT:   %specific_fn.loc11_39: <specific function> = specific_function %impl.elem1.loc11, @Int.as.AddWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.9c7ea8.1]
// CHECK:STDOUT:   %bound_method.loc11_39.2: <bound method> = bound_method %n.ref.loc11_37, %specific_fn.loc11_39
// CHECK:STDOUT:   %.loc11_37: %i32 = acquire_value %n.ref.loc11_37
// CHECK:STDOUT:   %.loc11_39.1: %Int.as.AddWith.impl.Op.type.333992.1 = specific_constant imports.%Core.Op.b91, @Int.as.AddWith.impl.3bc(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.AddWith.impl.Op.cfeb39.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.AddWith.impl.Op.type.333992.1 = name_ref Op, %.loc11_39.1 [concrete = constants.%Int.as.AddWith.impl.Op.cfeb39.1]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.bound: <bound method> = bound_method %.loc11_37, %Op.ref
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.AddWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.9c7ea8.2]
// CHECK:STDOUT:   %bound_method.loc11_39.3: <bound method> = bound_method %.loc11_37, %Int.as.AddWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc11_41: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc11_41.1: <bound method> = bound_method %int_1.loc11, %impl.elem0.loc11_41 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc11_41: <specific function> = specific_function %impl.elem0.loc11_41, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc11_41.2: <bound method> = bound_method %int_1.loc11, %specific_fn.loc11_41 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_41: init %i32 = call %bound_method.loc11_41.2(%int_1.loc11) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc11_41.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_41 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc11_41.2: %i32 = converted %int_1.loc11, %.loc11_41.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc11_39.3(%.loc11_37, %.loc11_41.2)
// CHECK:STDOUT:   %impl.elem0.loc11_35: %.f25 = impl_witness_access constants.%AssignWith.impl_witness.ffb, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.bbf]
// CHECK:STDOUT:   %bound_method.loc11_35.1: <bound method> = bound_method %n.ref.loc11_33, %impl.elem0.loc11_35
// CHECK:STDOUT:   %specific_fn.loc11_35: <specific function> = specific_function %impl.elem0.loc11_35, @Int.as.AssignWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.8e2]
// CHECK:STDOUT:   %bound_method.loc11_35.2: <bound method> = bound_method %n.ref.loc11_33, %specific_fn.loc11_35
// CHECK:STDOUT:   %.loc11_39.2: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc11_39.3: %i32 = converted %Int.as.AddWith.impl.Op.call, %.loc11_39.2
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc11_35.2(%n.ref.loc11_33, %.loc11_39.3)
// CHECK:STDOUT:   %n.ref.loc11_51: ref %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc11_51: %i32 = acquire_value %n.ref.loc11_51
// CHECK:STDOUT:   %impl.elem0.loc11_51: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc11_51.1: <bound method> = bound_method %.loc11_51, %impl.elem0.loc11_51
// CHECK:STDOUT:   %specific_fn.loc11_51: <specific function> = specific_function %impl.elem0.loc11_51, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc11_51.2: <bound method> = bound_method %.loc11_51, %specific_fn.loc11_51
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc11_51: init %i32 = call %bound_method.loc11_51.2(%.loc11_51)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call.loc11_51
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc11:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.6e3 = expr_pattern %None.ref [concrete] in {
// CHECK:STDOUT:       %None.ref: %OptInt = name_ref None, @OptInt.%None [concrete = constants.%OptInt.val]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %None.ref: %OptInt = name_ref None, @OptInt.%None [concrete = constants.%OptInt.val]
// CHECK:STDOUT:   %int_1.loc12: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc12_16.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc12_16.1: <bound method> = bound_method %int_1.loc12, %impl.elem0.loc12_16.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc12_16.1: <specific function> = specific_function %impl.elem0.loc12_16.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc12_16.2: <bound method> = bound_method %int_1.loc12, %specific_fn.loc12_16.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12_16: init %u1 = call %bound_method.loc12_16.2(%int_1.loc12) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc12_16.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12_16 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc12_16.2: %u1 = converted %int_1.loc12, %.loc12_16.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc12_16.3: ref %u1 = class_element_access %o.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc12_16.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc12_16.3: <bound method> = bound_method %.loc12_16.2, %impl.elem0.loc12_16.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:   %specific_fn.loc12_16.2: <specific function> = specific_function %impl.elem0.loc12_16.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc12_16.4: <bound method> = bound_method %.loc12_16.2, %specific_fn.loc12_16.2 [concrete = constants.%bound_method.6e8]
// CHECK:STDOUT:   %.loc12_16.4: %u1 = acquire_value %.loc12_16.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc12: init bool = call %bound_method.loc12_16.4(%.loc12_16.2, %.loc12_16.4)
// CHECK:STDOUT:   %.loc12_16.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc12
// CHECK:STDOUT:   %.loc12_16.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc12, %.loc12_16.5
// CHECK:STDOUT:   if %.loc12_16.6 br !match.case.then.loc12 else br !match.case.else.loc12
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc12:
// CHECK:STDOUT:   %int_0.loc12: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc12_29: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc12_29.1: <bound method> = bound_method %int_0.loc12, %impl.elem0.loc12_29 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc12_29: <specific function> = specific_function %impl.elem0.loc12_29, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc12_29.2: <bound method> = bound_method %int_0.loc12, %specific_fn.loc12_29 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12_29: init %i32 = call %bound_method.loc12_29.2(%int_0.loc12) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc12_29: init %i32 = converted %int_0.loc12, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12_29 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc12_29
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc12:
// CHECK:STDOUT:   br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT: !match.done:
// CHECK:STDOUT:   %int_1.loc14: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1.loc14: %.325 = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %bound_method.loc14_10: <bound method> = bound_method %int_1.loc14, %impl.elem1.loc14 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.call: init Core.IntLiteral = call %bound_method.loc14_10(%int_1.loc14) [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %impl.elem0.loc14: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc14_12.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %impl.elem0.loc14 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.0c3]
// CHECK:STDOUT:   %specific_fn.loc14: <specific function> = specific_function %impl.elem0.loc14, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc14_12.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %specific_fn.loc14 [concrete = constants.%bound_method.8ca]
// CHECK:STDOUT:   %.loc14_10.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %.loc14_10.2: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call, %.loc14_10.1 [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14: init %i32 = call %bound_method.loc14_12.2(%.loc14_10.2) [concrete = constants.%int_-1.782]
// CHECK:STDOUT:   %.loc14_12: init %i32 = converted %Core.IntLiteral.as.Negate.impl.Op.call, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14 [concrete = constants.%int_-1.782]
// CHECK:STDOUT:   return %.loc14_12
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_10.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_10.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_10.3(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- payload_var.carbon = $payload_var
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %OptInt: type = class_type @OptInt [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.ece: type = custom_layout_type {size=4, align=4, .Some@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %pattern_type.6e3: type = pattern_type %OptInt [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %To.586: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.bab: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.7d7, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.f70: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.bab) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.d2c: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.f70) [concrete]
// CHECK:STDOUT:   %.771: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.d2c, %ImplicitAs.facet.f70 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ba0: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264 [concrete]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %bound_method.86b: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %uninit: %.ece = uninitialized_value [concrete]
// CHECK:STDOUT:   %OptInt.val: %OptInt = struct_value (%int_1.5c2, %uninit) [concrete]
// CHECK:STDOUT:   %o.param_patt: %pattern_type.6e3 = value_param_pattern [concrete]
// CHECK:STDOUT:   %o.patt: %pattern_type.6e3 = wrapper_binding_pattern o, %o.param_patt [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.d94 = ref_binding_pattern n [concrete]
// CHECK:STDOUT:   %n.var_patt: %pattern_type.d94 = var_pattern %n.patt [concrete]
// CHECK:STDOUT:   %pattern_type.6e0: type = pattern_type %tuple.type.294 [concrete]
// CHECK:STDOUT:   %.b4a: %pattern_type.6e0 = tuple_pattern (%n.var_patt) [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.002: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.65a: %UInt.as.EqWith.impl.Equal.type.002 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.356: <witness> = impl_witness imports.%EqWith.impl_witness_table.fe4, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.a57: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.356) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ed9: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.a57) [concrete]
// CHECK:STDOUT:   %.b6b: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ed9, %EqWith.facet.a57 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.9d7: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.310: %UInt.as.EqWith.impl.Equal.type.9d7 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.fd1: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.c9f: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.310, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.c5d: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %AddWith.type.4f7: type = facet_type <@AddWith, @AddWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %U.51d: %ImplicitAs.type.7163d0.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.029bbd.1: type = fn_type @Int.as.AddWith.impl.Op.2, @Int.as.AddWith.impl.3bc(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.c90407.1: %Int.as.AddWith.impl.Op.type.029bbd.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.029bbd.2: type = fn_type @Int.as.AddWith.impl.Op.3, @Int.as.AddWith.impl.3bc(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.c90407.2: %Int.as.AddWith.impl.Op.type.029bbd.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d40: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %AddWith.impl_witness.de3: <witness> = impl_witness imports.%AddWith.impl_witness_table.add, @Int.as.AddWith.impl.3bc(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %AddWith.facet.9d2: %AddWith.type.4f7 = facet_value %i32, (%AddWith.impl_witness.de3) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.e0a: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(Core.IntLiteral, %AddWith.facet.9d2) [concrete]
// CHECK:STDOUT:   %.e2d: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.e0a, %AddWith.facet.9d2 [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.333992.1: type = fn_type @Int.as.AddWith.impl.Op.3, @Int.as.AddWith.impl.3bc(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.cfeb39.1: %Int.as.AddWith.impl.Op.type.333992.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.333992.2: type = fn_type @Int.as.AddWith.impl.Op.2, @Int.as.AddWith.impl.3bc(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.cfeb39.2: %Int.as.AddWith.impl.Op.type.333992.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.9c7ea8.1: <specific function> = specific_function %Int.as.AddWith.impl.Op.cfeb39.2, @Int.as.AddWith.impl.Op.2(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.9c7ea8.2: <specific function> = specific_function %Int.as.AddWith.impl.Op.cfeb39.1, @Int.as.AddWith.impl.Op.3(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet.d40 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.93f: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.7df: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %AssignWith.type.496: type = facet_type <@AssignWith, @AssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.b9a: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.749(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.924: %Int.as.AssignWith.impl.Op.type.b9a = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.impl_witness.ffb: <witness> = impl_witness imports.%AssignWith.impl_witness_table.b72, @Int.as.AssignWith.impl.749(%int_32) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.b5c: %AssignWith.type.496 = facet_value %i32, (%AssignWith.impl_witness.ffb) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.4f8: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%i32, %AssignWith.facet.b5c) [concrete]
// CHECK:STDOUT:   %.f25: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.4f8, %AssignWith.facet.b5c [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.d69: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.749(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.bbf: %Int.as.AssignWith.impl.Op.type.d69 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.8e2: <specific function> = specific_function %Int.as.AssignWith.impl.Op.bbf, @Int.as.AssignWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.aad: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %bound_method.6e8: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.98b: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %Negate.type: type = facet_type <@Negate> [concrete]
// CHECK:STDOUT:   %Negate.impl_witness: <witness> = impl_witness imports.%Negate.impl_witness_table [concrete]
// CHECK:STDOUT:   %Negate.facet: %Negate.type = facet_value Core.IntLiteral, (%Negate.impl_witness) [concrete]
// CHECK:STDOUT:   %Negate.WithSelf.Op.type.43b: type = fn_type @Negate.WithSelf.Op, @Negate.WithSelf(%Negate.facet) [concrete]
// CHECK:STDOUT:   %.325: type = fn_type_with_self_type %Negate.WithSelf.Op.type.43b, %Negate.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.type: type = fn_type @Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op: %Core.IntLiteral.as.Negate.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %int_-1.638: Core.IntLiteral = int_value -1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.0c3: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.8ca: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_-1.782: %i32 = int_value -1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT:   %Core.import_ref.770450.2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.4ee: @Int.as.AddWith.impl.3bc.%Int.as.AddWith.impl.Op.type.2 (%Int.as.AddWith.impl.Op.type.029bbd.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.3bc.%Int.as.AddWith.impl.Op.2 (constants.%Int.as.AddWith.impl.Op.c90407.1)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.add = impl_witness_table (%Core.import_ref.770450.2, %Core.import_ref.4ee), @Int.as.AddWith.impl.3bc [concrete]
// CHECK:STDOUT:   %Core.Op.b91: @Int.as.AddWith.impl.3bc.%Int.as.AddWith.impl.Op.type.1 (%Int.as.AddWith.impl.Op.type.029bbd.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AddWith.impl.3bc.%Int.as.AddWith.impl.Op.1 (constants.%Int.as.AddWith.impl.Op.c90407.2)]
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.f9c: @Int.as.AssignWith.impl.749.%Int.as.AssignWith.impl.Op.type (%Int.as.AssignWith.impl.Op.type.b9a) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.749.%Int.as.AssignWith.impl.Op (constants.%Int.as.AssignWith.impl.Op.924)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.b72 = impl_witness_table (%Core.import_ref.f9c), @Int.as.AssignWith.impl.749 [concrete]
// CHECK:STDOUT:   %Core.import_ref.abd = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9009: %Core.IntLiteral.as.Negate.impl.Op.type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %Negate.impl_witness_table = impl_witness_table (%Core.import_ref.abd, %Core.import_ref.9009), @Core.IntLiteral.as.Negate.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %o.param_patt: %pattern_type.6e3 = value_param_pattern [concrete = constants.%o.param_patt]
// CHECK:STDOUT:     %o.patt: %pattern_type.6e3 = wrapper_binding_pattern o, %o.param_patt [concrete = constants.%o.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc9 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc9: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc9: Core.Form = init_form %i32.loc9 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %o.param: %OptInt = value_param call_param0
// CHECK:STDOUT:     %OptInt.ref: type = name_ref OptInt, file.%OptInt.decl [concrete = constants.%OptInt]
// CHECK:STDOUT:     %o: %OptInt = wrapper_binding o, %o.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%o.param: %OptInt) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %o.ref: %OptInt = name_ref o, %o
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = ref_binding_pattern n [concrete = constants.%n.patt]
// CHECK:STDOUT:     %n.var_patt: %pattern_type.d94 = var_pattern %n.patt [concrete = constants.%n.var_patt]
// CHECK:STDOUT:     %.loc11_16: %pattern_type.6e0 = tuple_pattern (%n.var_patt) [concrete = constants.%.b4a]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc11: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc11_28.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc11_28.1: <bound method> = bound_method %int_0.loc11, %impl.elem0.loc11_28.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:   %specific_fn.loc11_28.1: <specific function> = specific_function %impl.elem0.loc11_28.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc11_28.2: <bound method> = bound_method %int_0.loc11, %specific_fn.loc11_28.1 [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_28: init %u1 = call %bound_method.loc11_28.2(%int_0.loc11) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc11_28.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_28 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc11_28.2: %u1 = converted %int_0.loc11, %.loc11_28.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc11_28.3: ref %u1 = class_element_access %o.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc11_28.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc11_28.3: <bound method> = bound_method %.loc11_28.2, %impl.elem0.loc11_28.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.fd1]
// CHECK:STDOUT:   %specific_fn.loc11_28.2: <specific function> = specific_function %impl.elem0.loc11_28.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc11_28.4: <bound method> = bound_method %.loc11_28.2, %specific_fn.loc11_28.2 [concrete = constants.%bound_method.c5d]
// CHECK:STDOUT:   %.loc11_28.4: %u1 = acquire_value %.loc11_28.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc11: init bool = call %bound_method.loc11_28.4(%.loc11_28.2, %.loc11_28.4)
// CHECK:STDOUT:   %.loc11_28.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc11
// CHECK:STDOUT:   %.loc11_28.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc11, %.loc11_28.5
// CHECK:STDOUT:   if %.loc11_28.6 br !match.case.then.loc11 else br !match.case.else.loc11
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc11:
// CHECK:STDOUT:   %.loc11_28.7: ref %.ece = class_element_access %o.ref, element1
// CHECK:STDOUT:   %.loc11_28.8: ref %tuple.type.294 = class_element_access %.loc11_28.7, element0
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %.loc11_28.8, element0
// CHECK:STDOUT:   %n.var: ref %i32 = var_storage %n.var_patt
// CHECK:STDOUT:   %.loc11_28.9: %i32 = acquire_value %tuple.elem0
// CHECK:STDOUT:   %impl.elem0.loc11_28.3: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc11_28.5: <bound method> = bound_method %.loc11_28.9, %impl.elem0.loc11_28.3
// CHECK:STDOUT:   %specific_fn.loc11_28.3: <specific function> = specific_function %impl.elem0.loc11_28.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc11_28.6: <bound method> = bound_method %.loc11_28.9, %specific_fn.loc11_28.3
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc11_28: init %i32 = call %bound_method.loc11_28.6(%.loc11_28.9)
// CHECK:STDOUT:   assign %n.var, %Int.as.Copy.impl.Op.call.loc11_28
// CHECK:STDOUT:   %i32.loc11: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %n: ref %i32 = wrapper_binding n, %n.var
// CHECK:STDOUT:   %n.ref.loc11_33: ref %i32 = name_ref n, %n
// CHECK:STDOUT:   %n.ref.loc11_37: ref %i32 = name_ref n, %n
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %impl.elem1.loc11: %.e2d = impl_witness_access constants.%AddWith.impl_witness.de3, element1 [concrete = constants.%Int.as.AddWith.impl.Op.cfeb39.2]
// CHECK:STDOUT:   %bound_method.loc11_39.1: <bound method> = bound_method %n.ref.loc11_37, %impl.elem1.loc11
// CHECK:STDOUT:   %specific_fn.loc11_39: <specific function> = specific_function %impl.elem1.loc11, @Int.as.AddWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.9c7ea8.1]
// CHECK:STDOUT:   %bound_method.loc11_39.2: <bound method> = bound_method %n.ref.loc11_37, %specific_fn.loc11_39
// CHECK:STDOUT:   %.loc11_37: %i32 = acquire_value %n.ref.loc11_37
// CHECK:STDOUT:   %.loc11_39.1: %Int.as.AddWith.impl.Op.type.333992.1 = specific_constant imports.%Core.Op.b91, @Int.as.AddWith.impl.3bc(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.AddWith.impl.Op.cfeb39.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.AddWith.impl.Op.type.333992.1 = name_ref Op, %.loc11_39.1 [concrete = constants.%Int.as.AddWith.impl.Op.cfeb39.1]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.bound: <bound method> = bound_method %.loc11_37, %Op.ref
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.AddWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.9c7ea8.2]
// CHECK:STDOUT:   %bound_method.loc11_39.3: <bound method> = bound_method %.loc11_37, %Int.as.AddWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc11_41: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc11_41.1: <bound method> = bound_method %int_2, %impl.elem0.loc11_41 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.93f]
// CHECK:STDOUT:   %specific_fn.loc11_41: <specific function> = specific_function %impl.elem0.loc11_41, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc11_41.2: <bound method> = bound_method %int_2, %specific_fn.loc11_41 [concrete = constants.%bound_method.7df]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_41: init %i32 = call %bound_method.loc11_41.2(%int_2) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc11_41.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_41 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc11_41.2: %i32 = converted %int_2, %.loc11_41.1 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc11_39.3(%.loc11_37, %.loc11_41.2)
// CHECK:STDOUT:   %impl.elem0.loc11_35: %.f25 = impl_witness_access constants.%AssignWith.impl_witness.ffb, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.bbf]
// CHECK:STDOUT:   %bound_method.loc11_35.1: <bound method> = bound_method %n.ref.loc11_33, %impl.elem0.loc11_35
// CHECK:STDOUT:   %specific_fn.loc11_35: <specific function> = specific_function %impl.elem0.loc11_35, @Int.as.AssignWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.8e2]
// CHECK:STDOUT:   %bound_method.loc11_35.2: <bound method> = bound_method %n.ref.loc11_33, %specific_fn.loc11_35
// CHECK:STDOUT:   %.loc11_39.2: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc11_39.3: %i32 = converted %Int.as.AddWith.impl.Op.call, %.loc11_39.2
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc11_35.2(%n.ref.loc11_33, %.loc11_39.3)
// CHECK:STDOUT:   %n.ref.loc11_51: ref %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc11_51: %i32 = acquire_value %n.ref.loc11_51
// CHECK:STDOUT:   %impl.elem0.loc11_51: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc11_51.1: <bound method> = bound_method %.loc11_51, %impl.elem0.loc11_51
// CHECK:STDOUT:   %specific_fn.loc11_51: <specific function> = specific_function %impl.elem0.loc11_51, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc11_51.2: <bound method> = bound_method %.loc11_51, %specific_fn.loc11_51
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call.loc11_51: init %i32 = call %bound_method.loc11_51.2(%.loc11_51)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call.loc11_51
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc11:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.6e3 = expr_pattern %None.ref [concrete] in {
// CHECK:STDOUT:       %None.ref: %OptInt = name_ref None, @OptInt.%None [concrete = constants.%OptInt.val]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %None.ref: %OptInt = name_ref None, @OptInt.%None [concrete = constants.%OptInt.val]
// CHECK:STDOUT:   %int_1.loc12: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc12_16.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc12_16.1: <bound method> = bound_method %int_1.loc12, %impl.elem0.loc12_16.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc12_16.1: <specific function> = specific_function %impl.elem0.loc12_16.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc12_16.2: <bound method> = bound_method %int_1.loc12, %specific_fn.loc12_16.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12_16: init %u1 = call %bound_method.loc12_16.2(%int_1.loc12) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc12_16.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12_16 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc12_16.2: %u1 = converted %int_1.loc12, %.loc12_16.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc12_16.3: ref %u1 = class_element_access %o.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc12_16.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc12_16.3: <bound method> = bound_method %.loc12_16.2, %impl.elem0.loc12_16.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:   %specific_fn.loc12_16.2: <specific function> = specific_function %impl.elem0.loc12_16.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc12_16.4: <bound method> = bound_method %.loc12_16.2, %specific_fn.loc12_16.2 [concrete = constants.%bound_method.6e8]
// CHECK:STDOUT:   %.loc12_16.4: %u1 = acquire_value %.loc12_16.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc12: init bool = call %bound_method.loc12_16.4(%.loc12_16.2, %.loc12_16.4)
// CHECK:STDOUT:   %.loc12_16.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc12
// CHECK:STDOUT:   %.loc12_16.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc12, %.loc12_16.5
// CHECK:STDOUT:   if %.loc12_16.6 br !match.case.then.loc12 else br !match.case.else.loc12
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc12:
// CHECK:STDOUT:   %int_0.loc12: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc12_29: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc12_29.1: <bound method> = bound_method %int_0.loc12, %impl.elem0.loc12_29 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc12_29: <specific function> = specific_function %impl.elem0.loc12_29, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc12_29.2: <bound method> = bound_method %int_0.loc12, %specific_fn.loc12_29 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12_29: init %i32 = call %bound_method.loc12_29.2(%int_0.loc12) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc12_29: init %i32 = converted %int_0.loc12, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12_29 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc12_29
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc12:
// CHECK:STDOUT:   br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT: !match.done:
// CHECK:STDOUT:   %int_1.loc14: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1.loc14: %.325 = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %bound_method.loc14_10: <bound method> = bound_method %int_1.loc14, %impl.elem1.loc14 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.call: init Core.IntLiteral = call %bound_method.loc14_10(%int_1.loc14) [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %impl.elem0.loc14: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc14_12.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %impl.elem0.loc14 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.0c3]
// CHECK:STDOUT:   %specific_fn.loc14: <specific function> = specific_function %impl.elem0.loc14, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc14_12.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %specific_fn.loc14 [concrete = constants.%bound_method.8ca]
// CHECK:STDOUT:   %.loc14_10.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %.loc14_10.2: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call, %.loc14_10.1 [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14: init %i32 = call %bound_method.loc14_12.2(%.loc14_10.2) [concrete = constants.%int_-1.782]
// CHECK:STDOUT:   %.loc14_12: init %i32 = converted %Core.IntLiteral.as.Negate.impl.Op.call, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14 [concrete = constants.%int_-1.782]
// CHECK:STDOUT:   return %.loc14_12
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_16.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_16.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- var_alternative_then_default.carbon = $var_alternative_then_default
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %OptInt: type = class_type @OptInt [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.ece: type = custom_layout_type {size=4, align=4, .Some@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %pattern_type.6e3: type = pattern_type %OptInt [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %To.586: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.bab: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.7d7, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.f70: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.bab) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.d2c: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.f70) [concrete]
// CHECK:STDOUT:   %.771: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.d2c, %ImplicitAs.facet.f70 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ba0: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264 [concrete]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %Use.type: type = fn_type @Use [concrete]
// CHECK:STDOUT:   %Use: %Use.type = struct_value () [concrete]
// CHECK:STDOUT:   %o.param_patt: %pattern_type.6e3 = value_param_pattern [concrete]
// CHECK:STDOUT:   %o.patt: %pattern_type.6e3 = wrapper_binding_pattern o, %o.param_patt [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %n.patt.031: %pattern_type.d94 = ref_binding_pattern n [concrete]
// CHECK:STDOUT:   %pattern_type.6e0: type = pattern_type %tuple.type.294 [concrete]
// CHECK:STDOUT:   %.8c5: %pattern_type.6e0 = tuple_pattern (%n.patt.031) [concrete]
// CHECK:STDOUT:   %.var_patt: %pattern_type.6e0 = var_pattern %.8c5 [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.002: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.65a: %UInt.as.EqWith.impl.Equal.type.002 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.356: <witness> = impl_witness imports.%EqWith.impl_witness_table.fe4, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.a57: %EqWith.type.ddb = facet_value %u1, (%EqWith.impl_witness.356) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.ed9: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.a57) [concrete]
// CHECK:STDOUT:   %.b6b: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.ed9, %EqWith.facet.a57 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.9d7: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.310: %UInt.as.EqWith.impl.Equal.type.9d7 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.c9f: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.310, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.c5d: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d40: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet.d40 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.98b: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %Negate.type: type = facet_type <@Negate> [concrete]
// CHECK:STDOUT:   %Negate.impl_witness: <witness> = impl_witness imports.%Negate.impl_witness_table [concrete]
// CHECK:STDOUT:   %Negate.facet: %Negate.type = facet_value Core.IntLiteral, (%Negate.impl_witness) [concrete]
// CHECK:STDOUT:   %Negate.WithSelf.Op.type.43b: type = fn_type @Negate.WithSelf.Op, @Negate.WithSelf(%Negate.facet) [concrete]
// CHECK:STDOUT:   %.325: type = fn_type_with_self_type %Negate.WithSelf.Op.type.43b, %Negate.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.type: type = fn_type @Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op: %Core.IntLiteral.as.Negate.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %int_-1.638: Core.IntLiteral = int_value -1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.0c3: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.8ca: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_-1.782: %i32 = int_value -1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.abd = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9009: %Core.IntLiteral.as.Negate.impl.Op.type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %Negate.impl_witness_table = impl_witness_table (%Core.import_ref.abd, %Core.import_ref.9009), @Core.IntLiteral.as.Negate.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %o.param_patt: %pattern_type.6e3 = value_param_pattern [concrete = constants.%o.param_patt]
// CHECK:STDOUT:     %o.patt: %pattern_type.6e3 = wrapper_binding_pattern o, %o.param_patt [concrete = constants.%o.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc18 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc18: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc18: Core.Form = init_form %i32.loc18 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %o.param: %OptInt = value_param call_param0
// CHECK:STDOUT:     %OptInt.ref: type = name_ref OptInt, file.%OptInt.decl [concrete = constants.%OptInt]
// CHECK:STDOUT:     %o: %OptInt = wrapper_binding o, %o.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%o.param: %OptInt) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %o.ref: %OptInt = name_ref o, %o
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %n.patt: %pattern_type.d94 = ref_binding_pattern n [concrete = constants.%n.patt.031]
// CHECK:STDOUT:     %.loc20_21: %pattern_type.6e0 = tuple_pattern (%n.patt) [concrete = constants.%.8c5]
// CHECK:STDOUT:     %.var_patt: %pattern_type.6e0 = var_pattern %.loc20_21 [concrete = constants.%.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc20: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc20_28.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc20_28.1: <bound method> = bound_method %int_0.loc20, %impl.elem0.loc20_28.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:   %specific_fn.loc20_28.1: <specific function> = specific_function %impl.elem0.loc20_28.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc20_28.2: <bound method> = bound_method %int_0.loc20, %specific_fn.loc20_28.1 [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20: init %u1 = call %bound_method.loc20_28.2(%int_0.loc20) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc20_28.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc20_28.2: %u1 = converted %int_0.loc20, %.loc20_28.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc20_28.3: ref %u1 = class_element_access %o.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc20_28.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc20_28.3: <bound method> = bound_method %.loc20_28.2, %impl.elem0.loc20_28.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc20_28.2: <specific function> = specific_function %impl.elem0.loc20_28.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc20_28.4: <bound method> = bound_method %.loc20_28.2, %specific_fn.loc20_28.2 [concrete = constants.%bound_method.c5d]
// CHECK:STDOUT:   %.loc20_28.4: %u1 = acquire_value %.loc20_28.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc20_28.4(%.loc20_28.2, %.loc20_28.4)
// CHECK:STDOUT:   %.loc20_28.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc20_28.6: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc20_28.5
// CHECK:STDOUT:   if %.loc20_28.6 br !match.case.then else br !match.case.else
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then:
// CHECK:STDOUT:   %.loc20_28.7: ref %.ece = class_element_access %o.ref, element1
// CHECK:STDOUT:   %.loc20_28.8: ref %tuple.type.294 = class_element_access %.loc20_28.7, element0
// CHECK:STDOUT:   %.var: ref %tuple.type.294 = var_storage %.var_patt
// CHECK:STDOUT:   %tuple.elem0.loc20_28: ref %i32 = tuple_access %.loc20_28.8, element0
// CHECK:STDOUT:   %.loc20_28.9: %i32 = acquire_value %tuple.elem0.loc20_28
// CHECK:STDOUT:   %impl.elem0.loc20_28.3: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc20_28.5: <bound method> = bound_method %.loc20_28.9, %impl.elem0.loc20_28.3
// CHECK:STDOUT:   %specific_fn.loc20_28.3: <specific function> = specific_function %impl.elem0.loc20_28.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc20_28.6: <bound method> = bound_method %.loc20_28.9, %specific_fn.loc20_28.3
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc20_28.6(%.loc20_28.9)
// CHECK:STDOUT:   %.loc20_28.10: init %tuple.type.294 to %.var = tuple_init (%Int.as.Copy.impl.Op.call)
// CHECK:STDOUT:   %.loc20_10: init %tuple.type.294 = converted %.loc20_28.8, %.loc20_28.10
// CHECK:STDOUT:   assign %.var, %.loc20_10
// CHECK:STDOUT:   %tuple.elem0.loc20_10: ref %i32 = tuple_access %.var, element0
// CHECK:STDOUT:   %i32.loc20: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %n: ref %i32 = wrapper_binding n, %tuple.elem0.loc20_10
// CHECK:STDOUT:   %Use.ref: %Use.type = name_ref Use, file.%Use.decl [concrete = constants.%Use]
// CHECK:STDOUT:   %n.ref: ref %i32 = name_ref n, %n
// CHECK:STDOUT:   %.loc20_37: %i32 = acquire_value %n.ref
// CHECK:STDOUT:   %Use.call: init %empty_tuple.type = call %Use.ref(%.loc20_37)
// CHECK:STDOUT:   br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else:
// CHECK:STDOUT:   %int_0.loc21: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc21: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc21_26.1: <bound method> = bound_method %int_0.loc21, %impl.elem0.loc21 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc21: <specific function> = specific_function %impl.elem0.loc21, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc21_26.2: <bound method> = bound_method %int_0.loc21, %specific_fn.loc21 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21: init %i32 = call %bound_method.loc21_26.2(%int_0.loc21) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc21: init %i32 = converted %int_0.loc21, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc21
// CHECK:STDOUT:
// CHECK:STDOUT: !match.done:
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1: %.325 = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %bound_method.loc23_10: <bound method> = bound_method %int_1, %impl.elem1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.call: init Core.IntLiteral = call %bound_method.loc23_10(%int_1) [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %impl.elem0.loc23: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc23_12.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %impl.elem0.loc23 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.0c3]
// CHECK:STDOUT:   %specific_fn.loc23: <specific function> = specific_function %impl.elem0.loc23, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc23_12.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %specific_fn.loc23 [concrete = constants.%bound_method.8ca]
// CHECK:STDOUT:   %.loc23_10.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %.loc23_10.2: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call, %.loc23_10.1 [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23: init %i32 = call %bound_method.loc23_12.2(%.loc23_10.2) [concrete = constants.%int_-1.782]
// CHECK:STDOUT:   %.loc23_12: init %i32 = converted %Core.IntLiteral.as.Negate.impl.Op.call, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23 [concrete = constants.%int_-1.782]
// CHECK:STDOUT:   return %.loc23_12
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc20_10.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc20_10.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc20_10.3(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
