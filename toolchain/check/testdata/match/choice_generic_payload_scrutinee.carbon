// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/match/choice_generic_payload_scrutinee.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/match/choice_generic_payload_scrutinee.carbon

// Risk R-2's counter-programs: scrutinee values of a payload-carrying generic
// choice produced by paths that complete NOTHING on the way in. The match
// gate's forced completion (`RequireCompleteType` at `MatchCondition`,
// W5-S3a) is what resolves the specific — with its payload-layout recompute
// and SF-6 check — before any repr read; without the forcing, `GetObjectRepr`
// on the unresolved specific would die on the value-block CHECK
// (sem_ir/generic.cpp).

// --- pointer_deref.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
choice P(T: type) {
  Both(x: T, y: T),
  Neither
}

// A pointer dereference completes nothing: completion has no nested
// `PointerType` case, a pointer's value representation is a copy, and
// `PerformPointerDereference` reads no representation. Only the match's own
// forcing establishes the pointee specific's layout.
fn F(p: P(i64)*) -> i32 {
  match (*p) {
    case .Neither => { return 0; }
    default => { return 1; }
  }
}
//@dump-sem-ir-end

// --- plib.carbon
library "plib";

choice P(T: type) {
  Both(x: T, y: T),
  Neither
}

fn MakeRuntime() -> P(i64) { return P(i64).Both(1, 2); }

// The RESTORED cross-file split's defining side (the W-069 ledger
// acceptance shape, upgraded to the RUNTIME-bound form per fork/w069/plan.md
// §8-A OQ-3): `g` binds through a function call, so its bound value has no
// constant and the importer's reference is served only by the promoted
// backing global at lowering (the W69b pointer-value-rep arm; lower-side pin
// in lower/testdata/let/import_choice.carbon).
//@dump-sem-ir-begin
let g: P(i64) = MakeRuntime();
//@dump-sem-ir-end

// The half-(b) boundary pin: a CONSTANT-bound sibling keeps importing as
// the alternative's constant (import_ref.cpp's non-constant-binding branch,
// landed at W5-S3b), never the promoted global.
//@dump-sem-ir-begin
let gc: P(i64) = P(i64).Neither;
//@dump-sem-ir-end

// --- imported_global.carbon
library "[[@TEST_NAME]]";

import library "plib";

// The importing side of the restored split: `g` is bound in plib to a
// runtime `MakeRuntime()` call and matched here. This split previously
// CRASHED lowering (function_context.cpp's missing-value CHECK — the W-069
// ledger item); check has always accepted it, which this golden pins. The
// choice and its specific are imported, so the R-2 question stands: nothing
// in this file defines `P`, and the match gate's forcing resolves the
// specific's definition — with the payload recompute — here.

//@dump-sem-ir-begin
fn F() -> i32 {
  match (g) {
    case .Neither => { return 0; }
    default => { return 1; }
  }
}
//@dump-sem-ir-end

// --- imported_global_constant.carbon
library "[[@TEST_NAME]]";

import library "plib";

// The constant-bound sibling consumed cross-file: `gc` imports with a
// `[concrete = ...]` constant (half (b)) and rides the constant path — the
// explicit boundary showing that the RUNTIME restoration above, not the
// constant binding, is what arbitrates the W-069 residue.

//@dump-sem-ir-begin
fn G() -> i32 {
  match (gc) {
    case .Neither => { return 0; }
    default => { return 1; }
  }
}
//@dump-sem-ir-end

// --- fail_all_payloads_rejected.carbon
library "[[@TEST_NAME]]";

// Plan §2.5(ii): a specific ALL of whose payloads are rejected degrades at
// the SCRUTINEE gate, not the exhaustiveness bail — the error witness makes
// `GetObjectRepr` return the error type, so `GetChoiceDiscriminantType`
// returns no discriminant and the match keeps the scrutinee TODO.
class C {}

// CHECK:STDERR:        ╭─┤ fail_all_payloads_rejected.carbon:[[@LINE+13]]:1
// CHECK:STDERR: ->     │ choice P(T: type) {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: choice alternative payload type `C` is not trivially copyable and
// CHECK:STDERR:        ·    ┃        destructible in this specific
// CHECK:STDERR:        ·    ┃        [ChoicePayloadNotTrivialInSpecific]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn F(p: P(C)) -> i32 {
// CHECK:STDERR:        ·      ───┬───
// CHECK:STDERR:        ·         ╰──┤ in monomorphization of `P(C)` here [ResolvingSpecificHere]
// CHECK:STDERR:        ·         ╰────┤ in completion of type `P(C)` here [InTypeCompletion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice P(T: type) {
  A(x: T),
  B(y: T)
}

fn F(p: P(C)) -> i32 {
  match (p) {
    default => { return 0; }
  }
  return -1;
}

// --- by_value_param.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
choice P(T: type) {
  Both(x: T, y: T),
  Neither
}

// The by-value-param PASSING pin (not a falsifier): parameter setup already
// completes the type, and the match's forcing is then a no-op.
fn F(p: P(i32)) -> i32 {
  match (p) {
    case .Neither => { return 0; }
    default => { return 1; }
  }
}

fn Call() -> i32 {
  let n: P(i32) = P(i32).Neither;
  return F(n);
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- pointer_deref.carbon = $pointer_deref
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %P.type: type = parameterized_class_name_type @P [concrete]
// CHECK:STDOUT:   %P.generic: %P.type = struct_value () [concrete]
// CHECK:STDOUT:   %P.e16: type = class_type @P, @P(%T.d9f) [symbolic]
// CHECK:STDOUT:   %pattern_type.e6836e.1: type = pattern_type %T.d9f [symbolic]
// CHECK:STDOUT:   %x.param_patt.488: %pattern_type.e6836e.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.c5e: %pattern_type.e6836e.1 = wrapper_binding_pattern x, %x.param_patt.488 [symbolic]
// CHECK:STDOUT:   %y.param_patt.dea: %pattern_type.e6836e.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %y.patt.86c: %pattern_type.e6836e.1 = wrapper_binding_pattern y, %y.param_patt.dea [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %require_complete.4b70cb.1: <witness> = require_complete_type %T.d9f [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.37b: <witness> = lookup_impl_witness %T.d9f, @Copy [symbolic]
// CHECK:STDOUT:   %tuple.type.39d: type = tuple_type (%T.d9f, %T.d9f) [symbolic]
// CHECK:STDOUT:   %.9275: type = custom_layout_type {size=0, align=0, .Both@0: %tuple.type.39d} [symbolic]
// CHECK:STDOUT:   %struct_type.discriminant.payload.696: type = struct_type {.discriminant: %u1, .payload: %.9275} [symbolic]
// CHECK:STDOUT:   %complete_type.ba8: <witness> = complete_type_witness %struct_type.discriminant.payload.696 [symbolic]
// CHECK:STDOUT:   %struct_type.discriminant: type = struct_type {.discriminant: %u1} [concrete]
// CHECK:STDOUT:   %_.param_patt: %pattern_type.e6836e.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %_.patt: %pattern_type.e6836e.1 = wrapper_binding_pattern _, %_.param_patt [symbolic]
// CHECK:STDOUT:   %.ed6: Core.Form = init_form %P.e16 [symbolic]
// CHECK:STDOUT:   %pattern_type.2d5: type = pattern_type %P.e16 [symbolic]
// CHECK:STDOUT:   %return.param_patt.73d: %pattern_type.2d5 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.809: %pattern_type.2d5 = return_slot_pattern %return.param_patt.73d, %P.e16 [symbolic]
// CHECK:STDOUT:   %P.Both.type.835: type = fn_type @P.Both, @P(%T.d9f) [symbolic]
// CHECK:STDOUT:   %P.Both.e3c: %P.Both.type.835 = struct_value () [symbolic]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %require_complete.27e: <witness> = require_complete_type %P.e16 [symbolic]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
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
// CHECK:STDOUT:   %Copy.facet.b0f: %Copy.type = facet_value %T.d9f, (%Copy.lookup_impl_witness.37b) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.d11: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.b0f) [symbolic]
// CHECK:STDOUT:   %.f1c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.d11, %Copy.facet.b0f [symbolic]
// CHECK:STDOUT:   %impl.elem0.989: %.f1c = impl_witness_access %Copy.lookup_impl_witness.37b, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.8fe: <specific function> = specific_impl_function %impl.elem0.989, @Copy.WithSelf.Op(%Copy.facet.b0f) [symbolic]
// CHECK:STDOUT:   %require_complete.b1a: <witness> = require_complete_type %tuple.type.39d [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %bound_method.86b: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %struct: %struct_type.discriminant = struct_value (%int_1.5c2) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.d31: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.97e: %UInt.as.Copy.impl.Op.type.d31 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.dff: <witness> = impl_witness imports.%Copy.impl_witness_table.bb0, @UInt.as.Copy.impl(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Copy.facet.47c: %Copy.type = facet_value %u1, (%Copy.impl_witness.dff) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.333: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.47c) [concrete]
// CHECK:STDOUT:   %.b74: type = fn_type_with_self_type %Copy.WithSelf.Op.type.333, %Copy.facet.47c [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.116: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.028: %UInt.as.Copy.impl.Op.type.116 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.Copy.impl.Op.028 [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %UInt.as.Copy.impl.Op.028, @UInt.as.Copy.impl.Op(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.357: <bound method> = bound_method %int_1.5c2, %UInt.as.Copy.impl.Op.specific_fn [concrete]
// CHECK:STDOUT:   %uninit.01b: %.9275 = uninitialized_value [symbolic]
// CHECK:STDOUT:   %P.val.a00: %P.e16 = struct_value (%int_1.5c2, %uninit.01b) [symbolic]
// CHECK:STDOUT:   %.801: ref %P.e16 = temporary invalid, %P.val.a00 [symbolic]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %P.627: type = class_type @P, @P(%i64) [concrete]
// CHECK:STDOUT:   %ptr.46f: type = ptr_type %P.627 [concrete]
// CHECK:STDOUT:   %pattern_type.a54: type = pattern_type %ptr.46f [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.a54 = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.a54 = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %x.param_patt.af9: %pattern_type.c0e = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.3ca: %pattern_type.c0e = wrapper_binding_pattern x, %x.param_patt.af9 [concrete]
// CHECK:STDOUT:   %y.param_patt.000: %pattern_type.c0e = value_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt.c1e: %pattern_type.c0e = wrapper_binding_pattern y, %y.param_patt.000 [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %complete_type.4a1: <witness> = complete_type_witness %i64.builtin [concrete]
// CHECK:STDOUT:   %tuple.type.fc1: type = tuple_type (%i64, %i64) [concrete]
// CHECK:STDOUT:   %.d43: type = custom_layout_type {size=16, align=8, .Both@0: %tuple.type.fc1} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.b29: type = struct_type {.discriminant: %u1, .payload: %.d43} [concrete]
// CHECK:STDOUT:   %complete_type.f21: <witness> = complete_type_witness %struct_type.discriminant.payload.b29 [concrete]
// CHECK:STDOUT:   %P.Both.type.721: type = fn_type @P.Both, @P(%i64) [concrete]
// CHECK:STDOUT:   %P.Both.e10: %P.Both.type.721 = struct_value () [concrete]
// CHECK:STDOUT:   %uninit.1e4: %.d43 = uninitialized_value [concrete]
// CHECK:STDOUT:   %P.val.859: %P.627 = struct_value (%int_1.5c2, %uninit.1e4) [concrete]
// CHECK:STDOUT:   %.dd8: ref %P.627 = temporary invalid, %P.val.859 [concrete]
// CHECK:STDOUT:   %pattern_type.698: type = pattern_type %P.627 [concrete]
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
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.c9f: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.310, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.6e8: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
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
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.6b5: @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op.type (%UInt.as.Copy.impl.Op.type.d31) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op (constants.%UInt.as.Copy.impl.Op.97e)]
// CHECK:STDOUT:   %Copy.impl_witness_table.bb0 = impl_witness_table (%Core.import_ref.6b5), @UInt.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT:   %Core.import_ref.6f5a: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5a), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %P.Both.decl: @P.%P.Both.type (%P.Both.type.835) = fn_decl @P.Both [symbolic = @P.%P.Both (constants.%P.Both.e3c)] {
// CHECK:STDOUT:     %_.param_patt.loc4_19.1: @P.Both.%pattern_type.loc4_19.1 (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %_.param_patt.loc4_19.3 (constants.%_.param_patt)]
// CHECK:STDOUT:     %_.patt.loc4_19.1: @P.Both.%pattern_type.loc4_19.1 (%pattern_type.e6836e.1) = wrapper_binding_pattern _, %_.param_patt.loc4_19.1 [symbolic = %_.patt.loc4_19.3 (constants.%_.patt)]
// CHECK:STDOUT:     %_.param_patt.loc4_19.2: @P.Both.%pattern_type.loc4_19.1 (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %_.param_patt.loc4_19.3 (constants.%_.param_patt)]
// CHECK:STDOUT:     %_.patt.loc4_19.2: @P.Both.%pattern_type.loc4_19.1 (%pattern_type.e6836e.1) = wrapper_binding_pattern _, %_.param_patt.loc4_19.2 [symbolic = %_.patt.loc4_19.3 (constants.%_.patt)]
// CHECK:STDOUT:     %return.param_patt.loc4_19.1: @P.Both.%pattern_type.loc4_19.2 (%pattern_type.2d5) = out_param_pattern [symbolic = %return.param_patt.loc4_19.2 (constants.%return.param_patt.73d)]
// CHECK:STDOUT:     %return.patt.loc4_19.1: @P.Both.%pattern_type.loc4_19.2 (%pattern_type.2d5) = return_slot_pattern %return.param_patt.loc4_19.1, %P.loc4_19.2 [symbolic = %return.patt.loc4_19.2 (constants.%return.patt.809)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %P.loc4_19.2: type = class_type @P, @P(constants.%T.d9f) [symbolic = %P.loc4_19.1 (constants.%P.e16)]
// CHECK:STDOUT:     %.loc4_19.11: Core.Form = init_form %P.loc4_19.2 [symbolic = %.loc4_19.8 (constants.%.ed6)]
// CHECK:STDOUT:     %_.param.loc4_19.1: @P.Both.%T (%T.d9f) = value_param call_param0
// CHECK:STDOUT:     %_.loc4_19.1: @P.Both.%T (%T.d9f) = wrapper_binding _, %_.param.loc4_19.1
// CHECK:STDOUT:     %_.param.loc4_19.2: @P.Both.%T (%T.d9f) = value_param call_param1
// CHECK:STDOUT:     %_.loc4_19.2: @P.Both.%T (%T.d9f) = wrapper_binding _, %_.param.loc4_19.2
// CHECK:STDOUT:     %return.param: ref @P.Both.%P.loc4_19.1 (%P.e16) = out_param call_param2
// CHECK:STDOUT:     %return: ref @P.Both.%P.loc4_19.1 (%P.e16) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %P.decl: %P.type = class_decl @P [concrete = constants.%P.generic] {
// CHECK:STDOUT:     %T.patt.loc4_11.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc4_11.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc4_13.1: type = splice_block %.loc4_13.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc4_13.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc4_11.2: type = symbolic_binding T, 0 [symbolic = %T.loc4_11.1 (constants.%T.d9f)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.a54 = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type.a54 = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc13_21: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %p.param: %ptr.46f = value_param call_param0
// CHECK:STDOUT:     %.loc13_15: type = splice_block %ptr [concrete = constants.%ptr.46f] {
// CHECK:STDOUT:       %P.ref: %P.type = name_ref P, file.%P.decl [concrete = constants.%P.generic]
// CHECK:STDOUT:       %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:       %P: type = class_type @P, @P(constants.%i64) [concrete = constants.%P.627]
// CHECK:STDOUT:       %ptr: type = ptr_type %P [concrete = constants.%ptr.46f]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %ptr.46f = wrapper_binding p, %p.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @P(%T.loc4_11.2: type) {
// CHECK:STDOUT:   %T.patt.loc4_11.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc4_11.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc4_11.1: type = symbolic_binding T, 0 [symbolic = %T.loc4_11.1 (constants.%T.d9f)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc4_11.1 [symbolic = %pattern_type (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %x.param_patt: @P.%pattern_type (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %x.param_patt (constants.%x.param_patt.488)]
// CHECK:STDOUT:   %x.patt: @P.%pattern_type (%pattern_type.e6836e.1) = wrapper_binding_pattern x, %x.param_patt [symbolic = %x.patt (constants.%x.patt.c5e)]
// CHECK:STDOUT:   %y.param_patt: @P.%pattern_type (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %y.param_patt (constants.%y.param_patt.dea)]
// CHECK:STDOUT:   %y.patt: @P.%pattern_type (%pattern_type.e6836e.1) = wrapper_binding_pattern y, %y.param_patt [symbolic = %y.patt (constants.%y.patt.86c)]
// CHECK:STDOUT:   %require_complete.loc5: <witness> = require_complete_type %T.loc4_11.1 [symbolic = %require_complete.loc5 (constants.%require_complete.4b70cb.1)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T.loc4_11.1, %T.loc4_11.1) [symbolic = %tuple.type (constants.%tuple.type.39d)]
// CHECK:STDOUT:   %.loc7_1.14: type = custom_layout_type {size=0, align=0, .Both@0: @P.%tuple.type (%tuple.type.39d)} [symbolic = %.loc7_1.14 (constants.%.9275)]
// CHECK:STDOUT:   %struct_type.discriminant.payload: type = struct_type {.discriminant: %u1, .payload: @P.%.loc7_1.14 (%.9275)} [symbolic = %struct_type.discriminant.payload (constants.%struct_type.discriminant.payload.696)]
// CHECK:STDOUT:   %complete_type.loc7_1.2: <witness> = complete_type_witness %struct_type.discriminant.payload [symbolic = %complete_type.loc7_1.2 (constants.%complete_type.ba8)]
// CHECK:STDOUT:   %P.Both.type: type = fn_type @P.Both, @P(%T.loc4_11.1) [symbolic = %P.Both.type (constants.%P.Both.type.835)]
// CHECK:STDOUT:   %P.Both: @P.%P.Both.type (%P.Both.type.835) = struct_value () [symbolic = %P.Both (constants.%P.Both.e3c)]
// CHECK:STDOUT:   %P: type = class_type @P, @P(%T.loc4_11.1) [symbolic = %P (constants.%P.e16)]
// CHECK:STDOUT:   %require_complete.loc7: <witness> = require_complete_type %P [symbolic = %require_complete.loc7 (constants.%require_complete.27e)]
// CHECK:STDOUT:   %uninit.loc7_1.2: @P.%.loc7_1.14 (%.9275) = uninitialized_value [symbolic = %uninit.loc7_1.2 (constants.%uninit.01b)]
// CHECK:STDOUT:   %P.val: @P.%P (%P.e16) = struct_value (constants.%int_1.5c2, %uninit.loc7_1.2) [symbolic = %P.val (constants.%P.val.a00)]
// CHECK:STDOUT:   %.loc7_1.15: ref @P.%P (%P.e16) = temporary invalid, %P.val [symbolic = %.loc7_1.15 (constants.%.801)]
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     %x.param: @P.%T.loc4_11.1 (%T.d9f) = value_param call_param0
// CHECK:STDOUT:     %T.ref.loc5_11: type = name_ref T, %T.loc4_11.2 [symbolic = %T.loc4_11.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %x: @P.%T.loc4_11.1 (%T.d9f) = wrapper_binding x, %x.param
// CHECK:STDOUT:     %y.param: @P.%T.loc4_11.1 (%T.d9f) = value_param call_param1
// CHECK:STDOUT:     %T.ref.loc5_17: type = name_ref T, %T.loc4_11.2 [symbolic = %T.loc4_11.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %y: @P.%T.loc4_11.1 (%T.d9f) = wrapper_binding y, %y.param
// CHECK:STDOUT:     %.loc7_1.1: type = custom_layout_type {size=0, align=0, .Both@0: %tuple.type.39d} [symbolic = %.loc7_1.14 (constants.%.9275)]
// CHECK:STDOUT:     %complete_type.loc7_1.1: <witness> = complete_type_witness constants.%struct_type.discriminant.payload.696 [symbolic = %complete_type.loc7_1.2 (constants.%complete_type.ba8)]
// CHECK:STDOUT:     %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem0.loc7_1.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:     %bound_method.loc7_1.1: <bound method> = bound_method %int_1, %impl.elem0.loc7_1.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:     %specific_fn.loc7_1.1: <specific function> = specific_function %impl.elem0.loc7_1.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:     %bound_method.loc7_1.2: <bound method> = bound_method %int_1, %specific_fn.loc7_1.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc7_1.2(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc7_1.2: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc7_1.3: %u1 = converted %int_1, %.loc7_1.2 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc7_1.4: %struct_type.discriminant = struct_literal (%.loc7_1.3) [concrete = constants.%struct]
// CHECK:STDOUT:     %impl.elem0.loc7_1.2: %.b74 = impl_witness_access constants.%Copy.impl_witness.dff, element0 [concrete = constants.%UInt.as.Copy.impl.Op.028]
// CHECK:STDOUT:     %bound_method.loc7_1.3: <bound method> = bound_method %.loc7_1.3, %impl.elem0.loc7_1.2 [concrete = constants.%UInt.as.Copy.impl.Op.bound]
// CHECK:STDOUT:     %specific_fn.loc7_1.2: <specific function> = specific_function %impl.elem0.loc7_1.2, @UInt.as.Copy.impl.Op(constants.%int_1.5b8) [concrete = constants.%UInt.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc7_1.4: <bound method> = bound_method %.loc7_1.3, %specific_fn.loc7_1.2 [concrete = constants.%bound_method.357]
// CHECK:STDOUT:     %UInt.as.Copy.impl.Op.call: init %u1 = call %bound_method.loc7_1.4(%.loc7_1.3) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc7_1.5: ref @P.%P (%P.e16) = temporary_storage
// CHECK:STDOUT:     %.loc7_1.6: ref %u1 = class_element_access %.loc7_1.5, element0
// CHECK:STDOUT:     %.loc7_1.7: init %u1 to %.loc7_1.6 = in_place_init %UInt.as.Copy.impl.Op.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc7_1.8: ref @P.%.loc7_1.14 (%.9275) = class_element_access %.loc7_1.5, element1
// CHECK:STDOUT:     %uninit.loc7_1.1: @P.%.loc7_1.14 (%.9275) = uninitialized_value [symbolic = %uninit.loc7_1.2 (constants.%uninit.01b)]
// CHECK:STDOUT:     %.loc7_1.9: init @P.%.loc7_1.14 (%.9275) to %.loc7_1.8 = in_place_init %uninit.loc7_1.1 [symbolic = %uninit.loc7_1.2 (constants.%uninit.01b)]
// CHECK:STDOUT:     %.loc7_1.10: init @P.%P (%P.e16) to %.loc7_1.5 = class_init (%.loc7_1.7, %.loc7_1.9) [symbolic = %P.val (constants.%P.val.a00)]
// CHECK:STDOUT:     %.loc7_1.11: init @P.%P (%P.e16) = converted %.loc7_1.4, %.loc7_1.10 [symbolic = %P.val (constants.%P.val.a00)]
// CHECK:STDOUT:     %.loc7_1.12: ref @P.%P (%P.e16) = temporary %.loc7_1.5, %.loc7_1.11 [symbolic = %.loc7_1.15 (constants.%.801)]
// CHECK:STDOUT:     %.loc7_1.13: @P.%P (%P.e16) = acquire_value %.loc7_1.12 [symbolic = %P.val (constants.%P.val.a00)]
// CHECK:STDOUT:     %Neither: @P.%P (%P.e16) = alias_binding Neither, %.loc7_1.13 [symbolic = %P.val (constants.%P.val.a00)]
// CHECK:STDOUT:     complete_type_witness = %complete_type.loc7_1.1
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%P.e16
// CHECK:STDOUT:     .T = <poisoned>
// CHECK:STDOUT:     .Both = generated.%P.Both.decl
// CHECK:STDOUT:     .Neither = %Neither
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @P.Both(@P.%T.loc4_11.2: type) {
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0 [symbolic = %T (constants.%T.d9f)]
// CHECK:STDOUT:   %pattern_type.loc4_19.1: type = pattern_type %T [symbolic = %pattern_type.loc4_19.1 (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %_.param_patt.loc4_19.3: @P.Both.%pattern_type.loc4_19.1 (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %_.param_patt.loc4_19.3 (constants.%_.param_patt)]
// CHECK:STDOUT:   %_.patt.loc4_19.3: @P.Both.%pattern_type.loc4_19.1 (%pattern_type.e6836e.1) = wrapper_binding_pattern _, %_.param_patt.loc4_19.3 [symbolic = %_.patt.loc4_19.3 (constants.%_.patt)]
// CHECK:STDOUT:   %P.loc4_19.1: type = class_type @P, @P(%T) [symbolic = %P.loc4_19.1 (constants.%P.e16)]
// CHECK:STDOUT:   %.loc4_19.8: Core.Form = init_form %P.loc4_19.1 [symbolic = %.loc4_19.8 (constants.%.ed6)]
// CHECK:STDOUT:   %pattern_type.loc4_19.2: type = pattern_type %P.loc4_19.1 [symbolic = %pattern_type.loc4_19.2 (constants.%pattern_type.2d5)]
// CHECK:STDOUT:   %return.param_patt.loc4_19.2: @P.Both.%pattern_type.loc4_19.2 (%pattern_type.2d5) = out_param_pattern [symbolic = %return.param_patt.loc4_19.2 (constants.%return.param_patt.73d)]
// CHECK:STDOUT:   %return.patt.loc4_19.2: @P.Both.%pattern_type.loc4_19.2 (%pattern_type.2d5) = return_slot_pattern %return.param_patt.loc4_19.2, %P.loc4_19.1 [symbolic = %return.patt.loc4_19.2 (constants.%return.patt.809)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc4_19.1: <witness> = require_complete_type %T [symbolic = %require_complete.loc4_19.1 (constants.%require_complete.4b70cb.1)]
// CHECK:STDOUT:   %require_complete.loc4_19.2: <witness> = require_complete_type %P.loc4_19.1 [symbolic = %require_complete.loc4_19.2 (constants.%require_complete.27e)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T, %T) [symbolic = %tuple.type (constants.%tuple.type.39d)]
// CHECK:STDOUT:   %.loc4_19.9: type = custom_layout_type {size=0, align=0, .Both@0: @P.Both.%tuple.type (%tuple.type.39d)} [symbolic = %.loc4_19.9 (constants.%.9275)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.loc4_19.3: <witness> = lookup_impl_witness %T, @Copy [symbolic = %Copy.lookup_impl_witness.loc4_19.3 (constants.%Copy.lookup_impl_witness.37b)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %T, (%Copy.lookup_impl_witness.loc4_19.3) [symbolic = %Copy.facet (constants.%Copy.facet.b0f)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.d11)]
// CHECK:STDOUT:   %.loc4_19.10: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet [symbolic = %.loc4_19.10 (constants.%.f1c)]
// CHECK:STDOUT:   %impl.elem0.loc4_19.4: @P.Both.%.loc4_19.10 (%.f1c) = impl_witness_access %Copy.lookup_impl_witness.loc4_19.3, element0 [symbolic = %impl.elem0.loc4_19.4 (constants.%impl.elem0.989)]
// CHECK:STDOUT:   %specific_impl_fn.loc4_19.3: <specific function> = specific_impl_function %impl.elem0.loc4_19.4, @Copy.WithSelf.Op(%Copy.facet) [symbolic = %specific_impl_fn.loc4_19.3 (constants.%specific_impl_fn.8fe)]
// CHECK:STDOUT:   %require_complete.loc4_19.3: <witness> = require_complete_type %tuple.type [symbolic = %require_complete.loc4_19.3 (constants.%require_complete.b1a)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%_.param.loc4_19.1: @P.Both.%T (%T.d9f), %_.param.loc4_19.2: @P.Both.%T (%T.d9f)) -> out %return.param: @P.Both.%P.loc4_19.1 (%P.e16) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %.loc4_19.1: ref %u1 = class_element_access %return.param, element0
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0.loc4_19.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:     %bound_method.loc4_19.1: <bound method> = bound_method %int_0, %impl.elem0.loc4_19.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0.loc4_19.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:     %bound_method.loc4_19.2: <bound method> = bound_method %int_0, %specific_fn [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc4_19.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc4_19.2: init %u1 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc4_19.3: init %u1 to %.loc4_19.1 = in_place_init %.loc4_19.2 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc4_19.4: ref @P.Both.%.loc4_19.9 (%.9275) = class_element_access %return.param, element1
// CHECK:STDOUT:     %.loc4_19.5: ref @P.Both.%tuple.type (%tuple.type.39d) = class_element_access %.loc4_19.4, element0
// CHECK:STDOUT:     %Copy.lookup_impl_witness.loc4_19.1: <witness> = lookup_impl_witness constants.%T.d9f, @Copy [symbolic = %Copy.lookup_impl_witness.loc4_19.3 (constants.%Copy.lookup_impl_witness.37b)]
// CHECK:STDOUT:     %impl.elem0.loc4_19.2: @P.Both.%.loc4_19.10 (%.f1c) = impl_witness_access %Copy.lookup_impl_witness.loc4_19.1, element0 [symbolic = %impl.elem0.loc4_19.4 (constants.%impl.elem0.989)]
// CHECK:STDOUT:     %bound_method.loc4_19.3: <bound method> = bound_method %_.param.loc4_19.1, %impl.elem0.loc4_19.2
// CHECK:STDOUT:     %specific_impl_fn.loc4_19.1: <specific function> = specific_impl_function %impl.elem0.loc4_19.2, @Copy.WithSelf.Op(constants.%Copy.facet.b0f) [symbolic = %specific_impl_fn.loc4_19.3 (constants.%specific_impl_fn.8fe)]
// CHECK:STDOUT:     %bound_method.loc4_19.4: <bound method> = bound_method %_.param.loc4_19.1, %specific_impl_fn.loc4_19.1
// CHECK:STDOUT:     %tuple.elem0: ref @P.Both.%T (%T.d9f) = tuple_access %.loc4_19.5, element0
// CHECK:STDOUT:     %Copy.WithSelf.Op.call.loc4_19.1: init @P.Both.%T (%T.d9f) to %tuple.elem0 = call %bound_method.loc4_19.4(%_.param.loc4_19.1)
// CHECK:STDOUT:     %Copy.lookup_impl_witness.loc4_19.2: <witness> = lookup_impl_witness constants.%T.d9f, @Copy [symbolic = %Copy.lookup_impl_witness.loc4_19.3 (constants.%Copy.lookup_impl_witness.37b)]
// CHECK:STDOUT:     %impl.elem0.loc4_19.3: @P.Both.%.loc4_19.10 (%.f1c) = impl_witness_access %Copy.lookup_impl_witness.loc4_19.2, element0 [symbolic = %impl.elem0.loc4_19.4 (constants.%impl.elem0.989)]
// CHECK:STDOUT:     %bound_method.loc4_19.5: <bound method> = bound_method %_.param.loc4_19.2, %impl.elem0.loc4_19.3
// CHECK:STDOUT:     %specific_impl_fn.loc4_19.2: <specific function> = specific_impl_function %impl.elem0.loc4_19.3, @Copy.WithSelf.Op(constants.%Copy.facet.b0f) [symbolic = %specific_impl_fn.loc4_19.3 (constants.%specific_impl_fn.8fe)]
// CHECK:STDOUT:     %bound_method.loc4_19.6: <bound method> = bound_method %_.param.loc4_19.2, %specific_impl_fn.loc4_19.2
// CHECK:STDOUT:     %tuple.elem1: ref @P.Both.%T (%T.d9f) = tuple_access %.loc4_19.5, element1
// CHECK:STDOUT:     %Copy.WithSelf.Op.call.loc4_19.2: init @P.Both.%T (%T.d9f) to %tuple.elem1 = call %bound_method.loc4_19.6(%_.param.loc4_19.2)
// CHECK:STDOUT:     %.loc5_19.1: @P.Both.%tuple.type (%tuple.type.39d) = tuple_literal (%Copy.WithSelf.Op.call.loc4_19.1, %Copy.WithSelf.Op.call.loc4_19.2)
// CHECK:STDOUT:     %.loc5_19.2: init @P.Both.%T (%T.d9f) to %tuple.elem0 = in_place_init %Copy.WithSelf.Op.call.loc4_19.1
// CHECK:STDOUT:     %.loc5_19.3: init @P.Both.%T (%T.d9f) to %tuple.elem1 = in_place_init %Copy.WithSelf.Op.call.loc4_19.2
// CHECK:STDOUT:     %.loc5_19.4: init @P.Both.%tuple.type (%tuple.type.39d) to %.loc4_19.5 = tuple_init (%.loc5_19.2, %.loc5_19.3)
// CHECK:STDOUT:     %.loc4_19.6: init @P.Both.%tuple.type (%tuple.type.39d) = converted %.loc5_19.1, %.loc5_19.4
// CHECK:STDOUT:     %.loc4_19.7: init @P.Both.%P.loc4_19.1 (%P.e16) to %return.param = class_init (%.loc4_19.3, %.loc4_19.6)
// CHECK:STDOUT:     return %.loc4_19.7 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%p.param: %ptr.46f) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %ptr.46f = name_ref p, %p
// CHECK:STDOUT:   %.loc14: ref %P.627 = deref %p.ref
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.698 = expr_pattern %Neither.ref [concrete] in {
// CHECK:STDOUT:       %.loc15_10.2: %P.627 = specific_constant @P.%Neither, @P(constants.%i64) [concrete = constants.%P.val.859]
// CHECK:STDOUT:       %Neither.ref: %P.627 = name_ref Neither, %.loc15_10.2 [concrete = constants.%P.val.859]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc15_10.1: %P.627 = splice_block %Neither.ref [concrete = constants.%P.val.859] {
// CHECK:STDOUT:     %.loc15_10.2: %P.627 = specific_constant @P.%Neither, @P(constants.%i64) [concrete = constants.%P.val.859]
// CHECK:STDOUT:     %Neither.ref: %P.627 = name_ref Neither, %.loc15_10.2 [concrete = constants.%P.val.859]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_1.loc15: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc15_19.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc15_19.1: <bound method> = bound_method %int_1.loc15, %impl.elem0.loc15_19.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc15_19.1: <specific function> = specific_function %impl.elem0.loc15_19.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc15_19.2: <bound method> = bound_method %int_1.loc15, %specific_fn.loc15_19.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15_19: init %u1 = call %bound_method.loc15_19.2(%int_1.loc15) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc15_19.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15_19 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc15_19.2: %u1 = converted %int_1.loc15, %.loc15_19.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc15_19.3: ref %u1 = class_element_access %.loc14, element0
// CHECK:STDOUT:   %impl.elem0.loc15_19.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc15_19.3: <bound method> = bound_method %.loc15_19.2, %impl.elem0.loc15_19.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc15_19.2: <specific function> = specific_function %impl.elem0.loc15_19.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc15_19.4: <bound method> = bound_method %.loc15_19.2, %specific_fn.loc15_19.2 [concrete = constants.%bound_method.6e8]
// CHECK:STDOUT:   %.loc15_19.4: %u1 = acquire_value %.loc15_19.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc15_19.4(%.loc15_19.2, %.loc15_19.4)
// CHECK:STDOUT:   %.loc15_19.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc15_19.6: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc15_19.5
// CHECK:STDOUT:   if %.loc15_19.6 br !match.case.then else br !match.case.else
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc15_32: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc15_32.1: <bound method> = bound_method %int_0, %impl.elem0.loc15_32 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc15_32: <specific function> = specific_function %impl.elem0.loc15_32, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc15_32.2: <bound method> = bound_method %int_0, %specific_fn.loc15_32 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15_32: init %i32 = call %bound_method.loc15_32.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc15_32: init %i32 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15_32 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc15_32
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else:
// CHECK:STDOUT:   %int_1.loc16: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc16: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc16_26.1: <bound method> = bound_method %int_1.loc16, %impl.elem0.loc16 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc16: <specific function> = specific_function %impl.elem0.loc16, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc16_26.2: <bound method> = bound_method %int_1.loc16, %specific_fn.loc16 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16: init %i32 = call %bound_method.loc16_26.2(%int_1.loc16) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc16: init %i32 = converted %int_1.loc16, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   return %.loc16
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_1.1(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_1.2(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_19.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_19.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_19.3(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @P(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc4_11.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc4_11.1 => constants.%T.d9f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @P.Both(constants.%T.d9f) {
// CHECK:STDOUT:   %T => constants.%T.d9f
// CHECK:STDOUT:   %pattern_type.loc4_19.1 => constants.%pattern_type.e6836e.1
// CHECK:STDOUT:   %_.param_patt.loc4_19.3 => constants.%_.param_patt
// CHECK:STDOUT:   %_.patt.loc4_19.3 => constants.%_.patt
// CHECK:STDOUT:   %P.loc4_19.1 => constants.%P.e16
// CHECK:STDOUT:   %.loc4_19.8 => constants.%.ed6
// CHECK:STDOUT:   %pattern_type.loc4_19.2 => constants.%pattern_type.2d5
// CHECK:STDOUT:   %return.param_patt.loc4_19.2 => constants.%return.param_patt.73d
// CHECK:STDOUT:   %return.patt.loc4_19.2 => constants.%return.patt.809
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @P(constants.%i64) {
// CHECK:STDOUT:   %T.patt.loc4_11.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc4_11.1 => constants.%i64
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.c0e
// CHECK:STDOUT:   %x.param_patt => constants.%x.param_patt.af9
// CHECK:STDOUT:   %x.patt => constants.%x.patt.3ca
// CHECK:STDOUT:   %y.param_patt => constants.%y.param_patt.000
// CHECK:STDOUT:   %y.patt => constants.%y.patt.c1e
// CHECK:STDOUT:   %require_complete.loc5 => constants.%complete_type.4a1
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.fc1
// CHECK:STDOUT:   %.loc7_1.14 => constants.%.d43
// CHECK:STDOUT:   %struct_type.discriminant.payload => constants.%struct_type.discriminant.payload.b29
// CHECK:STDOUT:   %complete_type.loc7_1.2 => constants.%complete_type.f21
// CHECK:STDOUT:   %P.Both.type => constants.%P.Both.type.721
// CHECK:STDOUT:   %P.Both => constants.%P.Both.e10
// CHECK:STDOUT:   %P => constants.%P.627
// CHECK:STDOUT:   %require_complete.loc7 => constants.%complete_type.f21
// CHECK:STDOUT:   %uninit.loc7_1.2 => constants.%uninit.1e4
// CHECK:STDOUT:   %P.val => constants.%P.val.859
// CHECK:STDOUT:   %.loc7_1.15 => constants.%.dd8
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- plib.carbon = $plib
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %P.type: type = parameterized_class_name_type @P [concrete]
// CHECK:STDOUT:   %P.generic: %P.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %P.627: type = class_type @P, @P(%i64) [concrete]
// CHECK:STDOUT:   %pattern_type.698: type = pattern_type %P.627 [concrete]
// CHECK:STDOUT:   %MakeRuntime.type: type = fn_type @MakeRuntime [concrete]
// CHECK:STDOUT:   %MakeRuntime: %MakeRuntime.type = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.fc1: type = tuple_type (%i64, %i64) [concrete]
// CHECK:STDOUT:   %.d43: type = custom_layout_type {size=16, align=8, .Both@0: %tuple.type.fc1} [concrete]
// CHECK:STDOUT:   %uninit.1e4: %.d43 = uninitialized_value [concrete]
// CHECK:STDOUT:   %P.val.859: %P.627 = struct_value (%int_1.5c2, %uninit.1e4) [concrete]
// CHECK:STDOUT:   %g.patt: %pattern_type.698 = value_binding_pattern g [concrete]
// CHECK:STDOUT:   %gc.patt: %pattern_type.698 = value_binding_pattern gc [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %.loc17: type = splice_block %P.loc17 [concrete = constants.%P.627] {
// CHECK:STDOUT:     %P.ref.loc17: %P.type = name_ref P, %P.decl [concrete = constants.%P.generic]
// CHECK:STDOUT:     %i64.loc17: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %P.loc17: type = class_type @P, @P(constants.%i64) [concrete = constants.%P.627]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %g.patt: %pattern_type.698 = value_binding_pattern g [concrete = constants.%g.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc24: type = splice_block %P.loc24 [concrete = constants.%P.627] {
// CHECK:STDOUT:     %P.ref.loc24: %P.type = name_ref P, %P.decl [concrete = constants.%P.generic]
// CHECK:STDOUT:     %i64.loc24: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %P.loc24: type = class_type @P, @P(constants.%i64) [concrete = constants.%P.627]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %gc: %P.627 = wrapper_binding gc, @__global_init.%Neither.ref
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %gc.patt: %pattern_type.698 = value_binding_pattern gc [concrete = constants.%gc.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @__global_init() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %MakeRuntime.ref: %MakeRuntime.type = name_ref MakeRuntime, file.%MakeRuntime.decl [concrete = constants.%MakeRuntime]
// CHECK:STDOUT:   %.loc17_29.1: ref %P.627 = temporary_storage
// CHECK:STDOUT:   %MakeRuntime.call: init %P.627 to %.loc17_29.1 = call %MakeRuntime.ref()
// CHECK:STDOUT:   %.loc17_29.2: ref %P.627 = temporary %.loc17_29.1, %MakeRuntime.call
// CHECK:STDOUT:   %.loc17_29.3: %P.627 = acquire_value %.loc17_29.2
// CHECK:STDOUT:   %g: %P.627 = wrapper_binding g, %.loc17_29.3
// CHECK:STDOUT:   %P.ref: %P.type = name_ref P, file.%P.decl [concrete = constants.%P.generic]
// CHECK:STDOUT:   %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %P: type = class_type @P, @P(constants.%i64) [concrete = constants.%P.627]
// CHECK:STDOUT:   %.loc24: %P.627 = specific_constant @P.%Neither, @P(constants.%i64) [concrete = constants.%P.val.859]
// CHECK:STDOUT:   %Neither.ref: %P.627 = name_ref Neither, %.loc24 [concrete = constants.%P.val.859]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- imported_global.carbon = $imported_global
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %tuple.type.39d: type = tuple_type (%T.d9f, %T.d9f) [symbolic]
// CHECK:STDOUT:   %.9275: type = custom_layout_type {size=0, align=0, .Both@0: %tuple.type.39d} [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %P.e16: type = class_type @P, @P(%T.d9f) [symbolic]
// CHECK:STDOUT:   %uninit.01b: %.9275 = uninitialized_value [symbolic]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %P.val.a00: %P.e16 = struct_value (%int_1.5c2, %uninit.01b) [symbolic]
// CHECK:STDOUT:   %P.627: type = class_type @P, @P(%i64) [concrete]
// CHECK:STDOUT:   %tuple.type.fc1: type = tuple_type (%i64, %i64) [concrete]
// CHECK:STDOUT:   %.d43: type = custom_layout_type {size=16, align=8, .Both@0: %tuple.type.fc1} [concrete]
// CHECK:STDOUT:   %uninit.1e4: %.d43 = uninitialized_value [concrete]
// CHECK:STDOUT:   %P.val.859: %P.627 = struct_value (%int_1.5c2, %uninit.1e4) [concrete]
// CHECK:STDOUT:   %pattern_type.698: type = pattern_type %P.627 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.586: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.bab: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.7d7, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.f70: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.bab) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.d2c: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.f70) [concrete]
// CHECK:STDOUT:   %.771: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.d2c, %ImplicitAs.facet.f70 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.86b: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264 [concrete]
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
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.c9f: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.310, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.6e8: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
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
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.g: %P.627 = import_ref Main//plib, g, loaded
// CHECK:STDOUT:   %Main.import_ref.4c0: @P.%P (%P.e16) = import_ref Main//plib, loc6_1, loaded [symbolic = @P.%P.val (constants.%P.val.a00)]
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc14: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %g.global_ref: %P.627 = global_ref imports.%Main.g
// CHECK:STDOUT:   %g.ref: %P.627 = name_ref g, %g.global_ref
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.698 = expr_pattern %Neither.ref [concrete] in {
// CHECK:STDOUT:       %.loc16_10.2: %P.627 = specific_constant imports.%Main.import_ref.4c0, @P(constants.%i64) [concrete = constants.%P.val.859]
// CHECK:STDOUT:       %Neither.ref: %P.627 = name_ref Neither, %.loc16_10.2 [concrete = constants.%P.val.859]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc16_10.1: %P.627 = splice_block %Neither.ref [concrete = constants.%P.val.859] {
// CHECK:STDOUT:     %.loc16_10.2: %P.627 = specific_constant imports.%Main.import_ref.4c0, @P(constants.%i64) [concrete = constants.%P.val.859]
// CHECK:STDOUT:     %Neither.ref: %P.627 = name_ref Neither, %.loc16_10.2 [concrete = constants.%P.val.859]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_1.loc16: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc16_19.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc16_19.1: <bound method> = bound_method %int_1.loc16, %impl.elem0.loc16_19.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc16_19.1: <specific function> = specific_function %impl.elem0.loc16_19.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc16_19.2: <bound method> = bound_method %int_1.loc16, %specific_fn.loc16_19.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_19: init %u1 = call %bound_method.loc16_19.2(%int_1.loc16) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc16_19.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_19 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc16_19.2: %u1 = converted %int_1.loc16, %.loc16_19.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc16_19.3: ref %u1 = class_element_access %g.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc16_19.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc16_19.3: <bound method> = bound_method %.loc16_19.2, %impl.elem0.loc16_19.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc16_19.2: <specific function> = specific_function %impl.elem0.loc16_19.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc16_19.4: <bound method> = bound_method %.loc16_19.2, %specific_fn.loc16_19.2 [concrete = constants.%bound_method.6e8]
// CHECK:STDOUT:   %.loc16_19.4: %u1 = acquire_value %.loc16_19.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc16_19.4(%.loc16_19.2, %.loc16_19.4)
// CHECK:STDOUT:   %.loc16_19.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc16_19.6: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc16_19.5
// CHECK:STDOUT:   if %.loc16_19.6 br !match.case.then else br !match.case.else
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc16_32: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc16_32.1: <bound method> = bound_method %int_0, %impl.elem0.loc16_32 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc16_32: <specific function> = specific_function %impl.elem0.loc16_32, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc16_32.2: <bound method> = bound_method %int_0, %specific_fn.loc16_32 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_32: init %i32 = call %bound_method.loc16_32.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc16_32: init %i32 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_32 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc16_32
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else:
// CHECK:STDOUT:   %int_1.loc17: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc17: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc17_26.1: <bound method> = bound_method %int_1.loc17, %impl.elem0.loc17 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc17: <specific function> = specific_function %impl.elem0.loc17, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc17_26.2: <bound method> = bound_method %int_1.loc17, %specific_fn.loc17 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc17: init %i32 = call %bound_method.loc17_26.2(%int_1.loc17) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc17: init %i32 = converted %int_1.loc17, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc17 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   return %.loc17
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_19.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_19.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc16_19.3(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- imported_global_constant.carbon = $imported_global_constant
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %tuple.type.39d: type = tuple_type (%T.d9f, %T.d9f) [symbolic]
// CHECK:STDOUT:   %.9275: type = custom_layout_type {size=0, align=0, .Both@0: %tuple.type.39d} [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %P.e16: type = class_type @P, @P(%T.d9f) [symbolic]
// CHECK:STDOUT:   %uninit.01b: %.9275 = uninitialized_value [symbolic]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %P.val.a00: %P.e16 = struct_value (%int_1.5c2, %uninit.01b) [symbolic]
// CHECK:STDOUT:   %P.627: type = class_type @P, @P(%i64) [concrete]
// CHECK:STDOUT:   %tuple.type.fc1: type = tuple_type (%i64, %i64) [concrete]
// CHECK:STDOUT:   %.d43: type = custom_layout_type {size=16, align=8, .Both@0: %tuple.type.fc1} [concrete]
// CHECK:STDOUT:   %uninit.1e4: %.d43 = uninitialized_value [concrete]
// CHECK:STDOUT:   %P.val.859: %P.627 = struct_value (%int_1.5c2, %uninit.1e4) [concrete]
// CHECK:STDOUT:   %pattern_type.698: type = pattern_type %P.627 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.586: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.bab: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.7d7, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.f70: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.bab) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.d2c: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.f70) [concrete]
// CHECK:STDOUT:   %.771: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.d2c, %ImplicitAs.facet.f70 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.86b: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264 [concrete]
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
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.c9f: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.310, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.6e8: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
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
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.gc: %P.627 = import_ref Main//plib, gc, loaded [concrete = constants.%P.val.859]
// CHECK:STDOUT:   %Main.import_ref.4c0: @P.%P (%P.e16) = import_ref Main//plib, loc6_1, loaded [symbolic = @P.%P.val (constants.%P.val.a00)]
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %G.decl: %G.type = fn_decl @G [concrete = constants.%G] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc11: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %gc.ref: %P.627 = name_ref gc, imports.%Main.gc [concrete = constants.%P.val.859]
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.698 = expr_pattern %Neither.ref [concrete] in {
// CHECK:STDOUT:       %.loc13_10.2: %P.627 = specific_constant imports.%Main.import_ref.4c0, @P(constants.%i64) [concrete = constants.%P.val.859]
// CHECK:STDOUT:       %Neither.ref: %P.627 = name_ref Neither, %.loc13_10.2 [concrete = constants.%P.val.859]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc13_10.1: %P.627 = splice_block %Neither.ref [concrete = constants.%P.val.859] {
// CHECK:STDOUT:     %.loc13_10.2: %P.627 = specific_constant imports.%Main.import_ref.4c0, @P(constants.%i64) [concrete = constants.%P.val.859]
// CHECK:STDOUT:     %Neither.ref: %P.627 = name_ref Neither, %.loc13_10.2 [concrete = constants.%P.val.859]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_1.loc13: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc13_19.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc13_19.1: <bound method> = bound_method %int_1.loc13, %impl.elem0.loc13_19.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc13_19.1: <specific function> = specific_function %impl.elem0.loc13_19.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc13_19.2: <bound method> = bound_method %int_1.loc13, %specific_fn.loc13_19.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_19: init %u1 = call %bound_method.loc13_19.2(%int_1.loc13) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc13_19.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_19 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc13_19.2: %u1 = converted %int_1.loc13, %.loc13_19.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc13_19.3: ref %u1 = class_element_access %gc.ref, element0 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %impl.elem0.loc13_19.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc13_19.3: <bound method> = bound_method %.loc13_19.2, %impl.elem0.loc13_19.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc13_19.2: <specific function> = specific_function %impl.elem0.loc13_19.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc13_19.4: <bound method> = bound_method %.loc13_19.2, %specific_fn.loc13_19.2 [concrete = constants.%bound_method.6e8]
// CHECK:STDOUT:   %.loc13_19.4: %u1 = acquire_value %.loc13_19.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc13_19.4(%.loc13_19.2, %.loc13_19.4)
// CHECK:STDOUT:   %.loc13_19.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc13_19.6: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc13_19.5
// CHECK:STDOUT:   if %.loc13_19.6 br !match.case.then else br !match.case.else
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc13_32: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc13_32.1: <bound method> = bound_method %int_0, %impl.elem0.loc13_32 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc13_32: <specific function> = specific_function %impl.elem0.loc13_32, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc13_32.2: <bound method> = bound_method %int_0, %specific_fn.loc13_32 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_32: init %i32 = call %bound_method.loc13_32.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc13_32: init %i32 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_32 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc13_32
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else:
// CHECK:STDOUT:   %int_1.loc14: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc14: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc14_26.1: <bound method> = bound_method %int_1.loc14, %impl.elem0.loc14 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc14: <specific function> = specific_function %impl.elem0.loc14, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc14_26.2: <bound method> = bound_method %int_1.loc14, %specific_fn.loc14 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14: init %i32 = call %bound_method.loc14_26.2(%int_1.loc14) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc14: init %i32 = converted %int_1.loc14, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   return %.loc14
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_19.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_19.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_19.3(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- by_value_param.carbon = $by_value_param
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %P.type: type = parameterized_class_name_type @P [concrete]
// CHECK:STDOUT:   %P.generic: %P.type = struct_value () [concrete]
// CHECK:STDOUT:   %P.e16: type = class_type @P, @P(%T.d9f) [symbolic]
// CHECK:STDOUT:   %pattern_type.e6836e.1: type = pattern_type %T.d9f [symbolic]
// CHECK:STDOUT:   %x.param_patt.488: %pattern_type.e6836e.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.c5e: %pattern_type.e6836e.1 = wrapper_binding_pattern x, %x.param_patt.488 [symbolic]
// CHECK:STDOUT:   %y.param_patt.dea: %pattern_type.e6836e.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %y.patt.86c: %pattern_type.e6836e.1 = wrapper_binding_pattern y, %y.param_patt.dea [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %require_complete.4b70cb.1: <witness> = require_complete_type %T.d9f [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.37b: <witness> = lookup_impl_witness %T.d9f, @Copy [symbolic]
// CHECK:STDOUT:   %tuple.type.39d: type = tuple_type (%T.d9f, %T.d9f) [symbolic]
// CHECK:STDOUT:   %.9275: type = custom_layout_type {size=0, align=0, .Both@0: %tuple.type.39d} [symbolic]
// CHECK:STDOUT:   %struct_type.discriminant.payload.696: type = struct_type {.discriminant: %u1, .payload: %.9275} [symbolic]
// CHECK:STDOUT:   %complete_type.ba8: <witness> = complete_type_witness %struct_type.discriminant.payload.696 [symbolic]
// CHECK:STDOUT:   %struct_type.discriminant: type = struct_type {.discriminant: %u1} [concrete]
// CHECK:STDOUT:   %_.param_patt: %pattern_type.e6836e.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %_.patt: %pattern_type.e6836e.1 = wrapper_binding_pattern _, %_.param_patt [symbolic]
// CHECK:STDOUT:   %.ed6: Core.Form = init_form %P.e16 [symbolic]
// CHECK:STDOUT:   %pattern_type.2d5: type = pattern_type %P.e16 [symbolic]
// CHECK:STDOUT:   %return.param_patt.73d: %pattern_type.2d5 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.809: %pattern_type.2d5 = return_slot_pattern %return.param_patt.73d, %P.e16 [symbolic]
// CHECK:STDOUT:   %P.Both.type.835: type = fn_type @P.Both, @P(%T.d9f) [symbolic]
// CHECK:STDOUT:   %P.Both.e3c: %P.Both.type.835 = struct_value () [symbolic]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %require_complete.27e: <witness> = require_complete_type %P.e16 [symbolic]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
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
// CHECK:STDOUT:   %Copy.facet.b0f: %Copy.type = facet_value %T.d9f, (%Copy.lookup_impl_witness.37b) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.d11: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.b0f) [symbolic]
// CHECK:STDOUT:   %.f1c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.d11, %Copy.facet.b0f [symbolic]
// CHECK:STDOUT:   %impl.elem0.989: %.f1c = impl_witness_access %Copy.lookup_impl_witness.37b, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.8fe: <specific function> = specific_impl_function %impl.elem0.989, @Copy.WithSelf.Op(%Copy.facet.b0f) [symbolic]
// CHECK:STDOUT:   %require_complete.b1a: <witness> = require_complete_type %tuple.type.39d [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %bound_method.86b: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %struct: %struct_type.discriminant = struct_value (%int_1.5c2) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.d31: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.97e: %UInt.as.Copy.impl.Op.type.d31 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.dff: <witness> = impl_witness imports.%Copy.impl_witness_table.bb0, @UInt.as.Copy.impl(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Copy.facet.47c: %Copy.type = facet_value %u1, (%Copy.impl_witness.dff) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.333: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.47c) [concrete]
// CHECK:STDOUT:   %.b74: type = fn_type_with_self_type %Copy.WithSelf.Op.type.333, %Copy.facet.47c [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.116: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.028: %UInt.as.Copy.impl.Op.type.116 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.Copy.impl.Op.028 [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %UInt.as.Copy.impl.Op.028, @UInt.as.Copy.impl.Op(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.357: <bound method> = bound_method %int_1.5c2, %UInt.as.Copy.impl.Op.specific_fn [concrete]
// CHECK:STDOUT:   %uninit.01b: %.9275 = uninitialized_value [symbolic]
// CHECK:STDOUT:   %P.val.a00: %P.e16 = struct_value (%int_1.5c2, %uninit.01b) [symbolic]
// CHECK:STDOUT:   %.801: ref %P.e16 = temporary invalid, %P.val.a00 [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %P.6d4: type = class_type @P, @P(%i32) [concrete]
// CHECK:STDOUT:   %pattern_type.94f: type = pattern_type %P.6d4 [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.94f = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.94f = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %x.param_patt.051: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.0f7: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt.051 [concrete]
// CHECK:STDOUT:   %y.param_patt.665: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt.e18: %pattern_type.d94 = wrapper_binding_pattern y, %y.param_patt.665 [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %tuple.type.35f: type = tuple_type (%i32, %i32) [concrete]
// CHECK:STDOUT:   %.434: type = custom_layout_type {size=8, align=4, .Both@0: %tuple.type.35f} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.6f3: type = struct_type {.discriminant: %u1, .payload: %.434} [concrete]
// CHECK:STDOUT:   %complete_type.15f: <witness> = complete_type_witness %struct_type.discriminant.payload.6f3 [concrete]
// CHECK:STDOUT:   %P.Both.type.a84: type = fn_type @P.Both, @P(%i32) [concrete]
// CHECK:STDOUT:   %P.Both.c61: %P.Both.type.a84 = struct_value () [concrete]
// CHECK:STDOUT:   %uninit.e1a: %.434 = uninitialized_value [concrete]
// CHECK:STDOUT:   %P.val.37c: %P.6d4 = struct_value (%int_1.5c2, %uninit.e1a) [concrete]
// CHECK:STDOUT:   %.195: ref %P.6d4 = temporary invalid, %P.val.37c [concrete]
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
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.c9f: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.310, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.6e8: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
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
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %Call.type: type = fn_type @Call [concrete]
// CHECK:STDOUT:   %Call: %Call.type = struct_value () [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.94f = value_binding_pattern n [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.6b5: @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op.type (%UInt.as.Copy.impl.Op.type.d31) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op (constants.%UInt.as.Copy.impl.Op.97e)]
// CHECK:STDOUT:   %Copy.impl_witness_table.bb0 = impl_witness_table (%Core.import_ref.6b5), @UInt.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT:   %Core.import_ref.6f5a: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5a), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %P.Both.decl: @P.%P.Both.type (%P.Both.type.835) = fn_decl @P.Both [symbolic = @P.%P.Both (constants.%P.Both.e3c)] {
// CHECK:STDOUT:     %_.param_patt.loc4_19.1: @P.Both.%pattern_type.loc4_19.1 (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %_.param_patt.loc4_19.3 (constants.%_.param_patt)]
// CHECK:STDOUT:     %_.patt.loc4_19.1: @P.Both.%pattern_type.loc4_19.1 (%pattern_type.e6836e.1) = wrapper_binding_pattern _, %_.param_patt.loc4_19.1 [symbolic = %_.patt.loc4_19.3 (constants.%_.patt)]
// CHECK:STDOUT:     %_.param_patt.loc4_19.2: @P.Both.%pattern_type.loc4_19.1 (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %_.param_patt.loc4_19.3 (constants.%_.param_patt)]
// CHECK:STDOUT:     %_.patt.loc4_19.2: @P.Both.%pattern_type.loc4_19.1 (%pattern_type.e6836e.1) = wrapper_binding_pattern _, %_.param_patt.loc4_19.2 [symbolic = %_.patt.loc4_19.3 (constants.%_.patt)]
// CHECK:STDOUT:     %return.param_patt.loc4_19.1: @P.Both.%pattern_type.loc4_19.2 (%pattern_type.2d5) = out_param_pattern [symbolic = %return.param_patt.loc4_19.2 (constants.%return.param_patt.73d)]
// CHECK:STDOUT:     %return.patt.loc4_19.1: @P.Both.%pattern_type.loc4_19.2 (%pattern_type.2d5) = return_slot_pattern %return.param_patt.loc4_19.1, %P.loc4_19.2 [symbolic = %return.patt.loc4_19.2 (constants.%return.patt.809)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %P.loc4_19.2: type = class_type @P, @P(constants.%T.d9f) [symbolic = %P.loc4_19.1 (constants.%P.e16)]
// CHECK:STDOUT:     %.loc4_19.11: Core.Form = init_form %P.loc4_19.2 [symbolic = %.loc4_19.8 (constants.%.ed6)]
// CHECK:STDOUT:     %_.param.loc4_19.1: @P.Both.%T (%T.d9f) = value_param call_param0
// CHECK:STDOUT:     %_.loc4_19.1: @P.Both.%T (%T.d9f) = wrapper_binding _, %_.param.loc4_19.1
// CHECK:STDOUT:     %_.param.loc4_19.2: @P.Both.%T (%T.d9f) = value_param call_param1
// CHECK:STDOUT:     %_.loc4_19.2: @P.Both.%T (%T.d9f) = wrapper_binding _, %_.param.loc4_19.2
// CHECK:STDOUT:     %return.param: ref @P.Both.%P.loc4_19.1 (%P.e16) = out_param call_param2
// CHECK:STDOUT:     %return: ref @P.Both.%P.loc4_19.1 (%P.e16) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %P.decl: %P.type = class_decl @P [concrete = constants.%P.generic] {
// CHECK:STDOUT:     %T.patt.loc4_11.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc4_11.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc4_13.1: type = splice_block %.loc4_13.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc4_13.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc4_11.2: type = symbolic_binding T, 0 [symbolic = %T.loc4_11.1 (constants.%T.d9f)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.94f = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type.94f = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc11_20 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc11_20: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc11_20: Core.Form = init_form %i32.loc11_20 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %p.param: %P.6d4 = value_param call_param0
// CHECK:STDOUT:     %.loc11_14: type = splice_block %P [concrete = constants.%P.6d4] {
// CHECK:STDOUT:       %P.ref: %P.type = name_ref P, file.%P.decl [concrete = constants.%P.generic]
// CHECK:STDOUT:       %i32.loc11_11: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %P: type = class_type @P, @P(constants.%i32) [concrete = constants.%P.6d4]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %P.6d4 = wrapper_binding p, %p.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Call.decl: %Call.type = fn_decl @Call [concrete = constants.%Call] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc18 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc18: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc18: Core.Form = init_form %i32.loc18 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @P(%T.loc4_11.2: type) {
// CHECK:STDOUT:   %T.patt.loc4_11.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc4_11.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc4_11.1: type = symbolic_binding T, 0 [symbolic = %T.loc4_11.1 (constants.%T.d9f)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc4_11.1 [symbolic = %pattern_type (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %x.param_patt: @P.%pattern_type (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %x.param_patt (constants.%x.param_patt.488)]
// CHECK:STDOUT:   %x.patt: @P.%pattern_type (%pattern_type.e6836e.1) = wrapper_binding_pattern x, %x.param_patt [symbolic = %x.patt (constants.%x.patt.c5e)]
// CHECK:STDOUT:   %y.param_patt: @P.%pattern_type (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %y.param_patt (constants.%y.param_patt.dea)]
// CHECK:STDOUT:   %y.patt: @P.%pattern_type (%pattern_type.e6836e.1) = wrapper_binding_pattern y, %y.param_patt [symbolic = %y.patt (constants.%y.patt.86c)]
// CHECK:STDOUT:   %require_complete.loc5: <witness> = require_complete_type %T.loc4_11.1 [symbolic = %require_complete.loc5 (constants.%require_complete.4b70cb.1)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T.loc4_11.1, %T.loc4_11.1) [symbolic = %tuple.type (constants.%tuple.type.39d)]
// CHECK:STDOUT:   %.loc7_1.14: type = custom_layout_type {size=0, align=0, .Both@0: @P.%tuple.type (%tuple.type.39d)} [symbolic = %.loc7_1.14 (constants.%.9275)]
// CHECK:STDOUT:   %struct_type.discriminant.payload: type = struct_type {.discriminant: %u1, .payload: @P.%.loc7_1.14 (%.9275)} [symbolic = %struct_type.discriminant.payload (constants.%struct_type.discriminant.payload.696)]
// CHECK:STDOUT:   %complete_type.loc7_1.2: <witness> = complete_type_witness %struct_type.discriminant.payload [symbolic = %complete_type.loc7_1.2 (constants.%complete_type.ba8)]
// CHECK:STDOUT:   %P.Both.type: type = fn_type @P.Both, @P(%T.loc4_11.1) [symbolic = %P.Both.type (constants.%P.Both.type.835)]
// CHECK:STDOUT:   %P.Both: @P.%P.Both.type (%P.Both.type.835) = struct_value () [symbolic = %P.Both (constants.%P.Both.e3c)]
// CHECK:STDOUT:   %P: type = class_type @P, @P(%T.loc4_11.1) [symbolic = %P (constants.%P.e16)]
// CHECK:STDOUT:   %require_complete.loc7: <witness> = require_complete_type %P [symbolic = %require_complete.loc7 (constants.%require_complete.27e)]
// CHECK:STDOUT:   %uninit.loc7_1.2: @P.%.loc7_1.14 (%.9275) = uninitialized_value [symbolic = %uninit.loc7_1.2 (constants.%uninit.01b)]
// CHECK:STDOUT:   %P.val: @P.%P (%P.e16) = struct_value (constants.%int_1.5c2, %uninit.loc7_1.2) [symbolic = %P.val (constants.%P.val.a00)]
// CHECK:STDOUT:   %.loc7_1.15: ref @P.%P (%P.e16) = temporary invalid, %P.val [symbolic = %.loc7_1.15 (constants.%.801)]
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     %x.param: @P.%T.loc4_11.1 (%T.d9f) = value_param call_param0
// CHECK:STDOUT:     %T.ref.loc5_11: type = name_ref T, %T.loc4_11.2 [symbolic = %T.loc4_11.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %x: @P.%T.loc4_11.1 (%T.d9f) = wrapper_binding x, %x.param
// CHECK:STDOUT:     %y.param: @P.%T.loc4_11.1 (%T.d9f) = value_param call_param1
// CHECK:STDOUT:     %T.ref.loc5_17: type = name_ref T, %T.loc4_11.2 [symbolic = %T.loc4_11.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %y: @P.%T.loc4_11.1 (%T.d9f) = wrapper_binding y, %y.param
// CHECK:STDOUT:     %.loc7_1.1: type = custom_layout_type {size=0, align=0, .Both@0: %tuple.type.39d} [symbolic = %.loc7_1.14 (constants.%.9275)]
// CHECK:STDOUT:     %complete_type.loc7_1.1: <witness> = complete_type_witness constants.%struct_type.discriminant.payload.696 [symbolic = %complete_type.loc7_1.2 (constants.%complete_type.ba8)]
// CHECK:STDOUT:     %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem0.loc7_1.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:     %bound_method.loc7_1.1: <bound method> = bound_method %int_1, %impl.elem0.loc7_1.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:     %specific_fn.loc7_1.1: <specific function> = specific_function %impl.elem0.loc7_1.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:     %bound_method.loc7_1.2: <bound method> = bound_method %int_1, %specific_fn.loc7_1.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc7_1.2(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc7_1.2: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc7_1.3: %u1 = converted %int_1, %.loc7_1.2 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc7_1.4: %struct_type.discriminant = struct_literal (%.loc7_1.3) [concrete = constants.%struct]
// CHECK:STDOUT:     %impl.elem0.loc7_1.2: %.b74 = impl_witness_access constants.%Copy.impl_witness.dff, element0 [concrete = constants.%UInt.as.Copy.impl.Op.028]
// CHECK:STDOUT:     %bound_method.loc7_1.3: <bound method> = bound_method %.loc7_1.3, %impl.elem0.loc7_1.2 [concrete = constants.%UInt.as.Copy.impl.Op.bound]
// CHECK:STDOUT:     %specific_fn.loc7_1.2: <specific function> = specific_function %impl.elem0.loc7_1.2, @UInt.as.Copy.impl.Op(constants.%int_1.5b8) [concrete = constants.%UInt.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc7_1.4: <bound method> = bound_method %.loc7_1.3, %specific_fn.loc7_1.2 [concrete = constants.%bound_method.357]
// CHECK:STDOUT:     %UInt.as.Copy.impl.Op.call: init %u1 = call %bound_method.loc7_1.4(%.loc7_1.3) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc7_1.5: ref @P.%P (%P.e16) = temporary_storage
// CHECK:STDOUT:     %.loc7_1.6: ref %u1 = class_element_access %.loc7_1.5, element0
// CHECK:STDOUT:     %.loc7_1.7: init %u1 to %.loc7_1.6 = in_place_init %UInt.as.Copy.impl.Op.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc7_1.8: ref @P.%.loc7_1.14 (%.9275) = class_element_access %.loc7_1.5, element1
// CHECK:STDOUT:     %uninit.loc7_1.1: @P.%.loc7_1.14 (%.9275) = uninitialized_value [symbolic = %uninit.loc7_1.2 (constants.%uninit.01b)]
// CHECK:STDOUT:     %.loc7_1.9: init @P.%.loc7_1.14 (%.9275) to %.loc7_1.8 = in_place_init %uninit.loc7_1.1 [symbolic = %uninit.loc7_1.2 (constants.%uninit.01b)]
// CHECK:STDOUT:     %.loc7_1.10: init @P.%P (%P.e16) to %.loc7_1.5 = class_init (%.loc7_1.7, %.loc7_1.9) [symbolic = %P.val (constants.%P.val.a00)]
// CHECK:STDOUT:     %.loc7_1.11: init @P.%P (%P.e16) = converted %.loc7_1.4, %.loc7_1.10 [symbolic = %P.val (constants.%P.val.a00)]
// CHECK:STDOUT:     %.loc7_1.12: ref @P.%P (%P.e16) = temporary %.loc7_1.5, %.loc7_1.11 [symbolic = %.loc7_1.15 (constants.%.801)]
// CHECK:STDOUT:     %.loc7_1.13: @P.%P (%P.e16) = acquire_value %.loc7_1.12 [symbolic = %P.val (constants.%P.val.a00)]
// CHECK:STDOUT:     %Neither: @P.%P (%P.e16) = alias_binding Neither, %.loc7_1.13 [symbolic = %P.val (constants.%P.val.a00)]
// CHECK:STDOUT:     complete_type_witness = %complete_type.loc7_1.1
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%P.e16
// CHECK:STDOUT:     .T = <poisoned>
// CHECK:STDOUT:     .Both = generated.%P.Both.decl
// CHECK:STDOUT:     .Neither = %Neither
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @P.Both(@P.%T.loc4_11.2: type) {
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0 [symbolic = %T (constants.%T.d9f)]
// CHECK:STDOUT:   %pattern_type.loc4_19.1: type = pattern_type %T [symbolic = %pattern_type.loc4_19.1 (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %_.param_patt.loc4_19.3: @P.Both.%pattern_type.loc4_19.1 (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %_.param_patt.loc4_19.3 (constants.%_.param_patt)]
// CHECK:STDOUT:   %_.patt.loc4_19.3: @P.Both.%pattern_type.loc4_19.1 (%pattern_type.e6836e.1) = wrapper_binding_pattern _, %_.param_patt.loc4_19.3 [symbolic = %_.patt.loc4_19.3 (constants.%_.patt)]
// CHECK:STDOUT:   %P.loc4_19.1: type = class_type @P, @P(%T) [symbolic = %P.loc4_19.1 (constants.%P.e16)]
// CHECK:STDOUT:   %.loc4_19.8: Core.Form = init_form %P.loc4_19.1 [symbolic = %.loc4_19.8 (constants.%.ed6)]
// CHECK:STDOUT:   %pattern_type.loc4_19.2: type = pattern_type %P.loc4_19.1 [symbolic = %pattern_type.loc4_19.2 (constants.%pattern_type.2d5)]
// CHECK:STDOUT:   %return.param_patt.loc4_19.2: @P.Both.%pattern_type.loc4_19.2 (%pattern_type.2d5) = out_param_pattern [symbolic = %return.param_patt.loc4_19.2 (constants.%return.param_patt.73d)]
// CHECK:STDOUT:   %return.patt.loc4_19.2: @P.Both.%pattern_type.loc4_19.2 (%pattern_type.2d5) = return_slot_pattern %return.param_patt.loc4_19.2, %P.loc4_19.1 [symbolic = %return.patt.loc4_19.2 (constants.%return.patt.809)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc4_19.1: <witness> = require_complete_type %T [symbolic = %require_complete.loc4_19.1 (constants.%require_complete.4b70cb.1)]
// CHECK:STDOUT:   %require_complete.loc4_19.2: <witness> = require_complete_type %P.loc4_19.1 [symbolic = %require_complete.loc4_19.2 (constants.%require_complete.27e)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T, %T) [symbolic = %tuple.type (constants.%tuple.type.39d)]
// CHECK:STDOUT:   %.loc4_19.9: type = custom_layout_type {size=0, align=0, .Both@0: @P.Both.%tuple.type (%tuple.type.39d)} [symbolic = %.loc4_19.9 (constants.%.9275)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.loc4_19.3: <witness> = lookup_impl_witness %T, @Copy [symbolic = %Copy.lookup_impl_witness.loc4_19.3 (constants.%Copy.lookup_impl_witness.37b)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %T, (%Copy.lookup_impl_witness.loc4_19.3) [symbolic = %Copy.facet (constants.%Copy.facet.b0f)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.d11)]
// CHECK:STDOUT:   %.loc4_19.10: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet [symbolic = %.loc4_19.10 (constants.%.f1c)]
// CHECK:STDOUT:   %impl.elem0.loc4_19.4: @P.Both.%.loc4_19.10 (%.f1c) = impl_witness_access %Copy.lookup_impl_witness.loc4_19.3, element0 [symbolic = %impl.elem0.loc4_19.4 (constants.%impl.elem0.989)]
// CHECK:STDOUT:   %specific_impl_fn.loc4_19.3: <specific function> = specific_impl_function %impl.elem0.loc4_19.4, @Copy.WithSelf.Op(%Copy.facet) [symbolic = %specific_impl_fn.loc4_19.3 (constants.%specific_impl_fn.8fe)]
// CHECK:STDOUT:   %require_complete.loc4_19.3: <witness> = require_complete_type %tuple.type [symbolic = %require_complete.loc4_19.3 (constants.%require_complete.b1a)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%_.param.loc4_19.1: @P.Both.%T (%T.d9f), %_.param.loc4_19.2: @P.Both.%T (%T.d9f)) -> out %return.param: @P.Both.%P.loc4_19.1 (%P.e16) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %.loc4_19.1: ref %u1 = class_element_access %return.param, element0
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0.loc4_19.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:     %bound_method.loc4_19.1: <bound method> = bound_method %int_0, %impl.elem0.loc4_19.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0.loc4_19.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:     %bound_method.loc4_19.2: <bound method> = bound_method %int_0, %specific_fn [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc4_19.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc4_19.2: init %u1 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc4_19.3: init %u1 to %.loc4_19.1 = in_place_init %.loc4_19.2 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc4_19.4: ref @P.Both.%.loc4_19.9 (%.9275) = class_element_access %return.param, element1
// CHECK:STDOUT:     %.loc4_19.5: ref @P.Both.%tuple.type (%tuple.type.39d) = class_element_access %.loc4_19.4, element0
// CHECK:STDOUT:     %Copy.lookup_impl_witness.loc4_19.1: <witness> = lookup_impl_witness constants.%T.d9f, @Copy [symbolic = %Copy.lookup_impl_witness.loc4_19.3 (constants.%Copy.lookup_impl_witness.37b)]
// CHECK:STDOUT:     %impl.elem0.loc4_19.2: @P.Both.%.loc4_19.10 (%.f1c) = impl_witness_access %Copy.lookup_impl_witness.loc4_19.1, element0 [symbolic = %impl.elem0.loc4_19.4 (constants.%impl.elem0.989)]
// CHECK:STDOUT:     %bound_method.loc4_19.3: <bound method> = bound_method %_.param.loc4_19.1, %impl.elem0.loc4_19.2
// CHECK:STDOUT:     %specific_impl_fn.loc4_19.1: <specific function> = specific_impl_function %impl.elem0.loc4_19.2, @Copy.WithSelf.Op(constants.%Copy.facet.b0f) [symbolic = %specific_impl_fn.loc4_19.3 (constants.%specific_impl_fn.8fe)]
// CHECK:STDOUT:     %bound_method.loc4_19.4: <bound method> = bound_method %_.param.loc4_19.1, %specific_impl_fn.loc4_19.1
// CHECK:STDOUT:     %tuple.elem0: ref @P.Both.%T (%T.d9f) = tuple_access %.loc4_19.5, element0
// CHECK:STDOUT:     %Copy.WithSelf.Op.call.loc4_19.1: init @P.Both.%T (%T.d9f) to %tuple.elem0 = call %bound_method.loc4_19.4(%_.param.loc4_19.1)
// CHECK:STDOUT:     %Copy.lookup_impl_witness.loc4_19.2: <witness> = lookup_impl_witness constants.%T.d9f, @Copy [symbolic = %Copy.lookup_impl_witness.loc4_19.3 (constants.%Copy.lookup_impl_witness.37b)]
// CHECK:STDOUT:     %impl.elem0.loc4_19.3: @P.Both.%.loc4_19.10 (%.f1c) = impl_witness_access %Copy.lookup_impl_witness.loc4_19.2, element0 [symbolic = %impl.elem0.loc4_19.4 (constants.%impl.elem0.989)]
// CHECK:STDOUT:     %bound_method.loc4_19.5: <bound method> = bound_method %_.param.loc4_19.2, %impl.elem0.loc4_19.3
// CHECK:STDOUT:     %specific_impl_fn.loc4_19.2: <specific function> = specific_impl_function %impl.elem0.loc4_19.3, @Copy.WithSelf.Op(constants.%Copy.facet.b0f) [symbolic = %specific_impl_fn.loc4_19.3 (constants.%specific_impl_fn.8fe)]
// CHECK:STDOUT:     %bound_method.loc4_19.6: <bound method> = bound_method %_.param.loc4_19.2, %specific_impl_fn.loc4_19.2
// CHECK:STDOUT:     %tuple.elem1: ref @P.Both.%T (%T.d9f) = tuple_access %.loc4_19.5, element1
// CHECK:STDOUT:     %Copy.WithSelf.Op.call.loc4_19.2: init @P.Both.%T (%T.d9f) to %tuple.elem1 = call %bound_method.loc4_19.6(%_.param.loc4_19.2)
// CHECK:STDOUT:     %.loc5_19.1: @P.Both.%tuple.type (%tuple.type.39d) = tuple_literal (%Copy.WithSelf.Op.call.loc4_19.1, %Copy.WithSelf.Op.call.loc4_19.2)
// CHECK:STDOUT:     %.loc5_19.2: init @P.Both.%T (%T.d9f) to %tuple.elem0 = in_place_init %Copy.WithSelf.Op.call.loc4_19.1
// CHECK:STDOUT:     %.loc5_19.3: init @P.Both.%T (%T.d9f) to %tuple.elem1 = in_place_init %Copy.WithSelf.Op.call.loc4_19.2
// CHECK:STDOUT:     %.loc5_19.4: init @P.Both.%tuple.type (%tuple.type.39d) to %.loc4_19.5 = tuple_init (%.loc5_19.2, %.loc5_19.3)
// CHECK:STDOUT:     %.loc4_19.6: init @P.Both.%tuple.type (%tuple.type.39d) = converted %.loc5_19.1, %.loc5_19.4
// CHECK:STDOUT:     %.loc4_19.7: init @P.Both.%P.loc4_19.1 (%P.e16) to %return.param = class_init (%.loc4_19.3, %.loc4_19.6)
// CHECK:STDOUT:     return %.loc4_19.7 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%p.param: %P.6d4) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %P.6d4 = name_ref p, %p
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.94f = expr_pattern %Neither.ref [concrete] in {
// CHECK:STDOUT:       %.loc13_10.2: %P.6d4 = specific_constant @P.%Neither, @P(constants.%i32) [concrete = constants.%P.val.37c]
// CHECK:STDOUT:       %Neither.ref: %P.6d4 = name_ref Neither, %.loc13_10.2 [concrete = constants.%P.val.37c]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc13_10.1: %P.6d4 = splice_block %Neither.ref [concrete = constants.%P.val.37c] {
// CHECK:STDOUT:     %.loc13_10.2: %P.6d4 = specific_constant @P.%Neither, @P(constants.%i32) [concrete = constants.%P.val.37c]
// CHECK:STDOUT:     %Neither.ref: %P.6d4 = name_ref Neither, %.loc13_10.2 [concrete = constants.%P.val.37c]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_1.loc13: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc13_19.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc13_19.1: <bound method> = bound_method %int_1.loc13, %impl.elem0.loc13_19.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc13_19.1: <specific function> = specific_function %impl.elem0.loc13_19.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc13_19.2: <bound method> = bound_method %int_1.loc13, %specific_fn.loc13_19.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_19: init %u1 = call %bound_method.loc13_19.2(%int_1.loc13) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc13_19.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_19 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc13_19.2: %u1 = converted %int_1.loc13, %.loc13_19.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc13_19.3: ref %u1 = class_element_access %p.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc13_19.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc13_19.3: <bound method> = bound_method %.loc13_19.2, %impl.elem0.loc13_19.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc13_19.2: <specific function> = specific_function %impl.elem0.loc13_19.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc13_19.4: <bound method> = bound_method %.loc13_19.2, %specific_fn.loc13_19.2 [concrete = constants.%bound_method.6e8]
// CHECK:STDOUT:   %.loc13_19.4: %u1 = acquire_value %.loc13_19.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc13_19.4(%.loc13_19.2, %.loc13_19.4)
// CHECK:STDOUT:   %.loc13_19.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc13_19.6: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc13_19.5
// CHECK:STDOUT:   if %.loc13_19.6 br !match.case.then else br !match.case.else
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc13_32: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc13_32.1: <bound method> = bound_method %int_0, %impl.elem0.loc13_32 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc13_32: <specific function> = specific_function %impl.elem0.loc13_32, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc13_32.2: <bound method> = bound_method %int_0, %specific_fn.loc13_32 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_32: init %i32 = call %bound_method.loc13_32.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc13_32: init %i32 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_32 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc13_32
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else:
// CHECK:STDOUT:   %int_1.loc14: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc14: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc14_26.1: <bound method> = bound_method %int_1.loc14, %impl.elem0.loc14 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc14: <specific function> = specific_function %impl.elem0.loc14, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc14_26.2: <bound method> = bound_method %int_1.loc14, %specific_fn.loc14 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14: init %i32 = call %bound_method.loc14_26.2(%int_1.loc14) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc14: init %i32 = converted %int_1.loc14, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   return %.loc14
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_1.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc7_1.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_19.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_19.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_19.3(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %P.ref.loc19_19: %P.type = name_ref P, file.%P.decl [concrete = constants.%P.generic]
// CHECK:STDOUT:   %i32.loc19_21: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %P.loc19_24: type = class_type @P, @P(constants.%i32) [concrete = constants.%P.6d4]
// CHECK:STDOUT:   %.loc19_25: %P.6d4 = specific_constant @P.%Neither, @P(constants.%i32) [concrete = constants.%P.val.37c]
// CHECK:STDOUT:   %Neither.ref: %P.6d4 = name_ref Neither, %.loc19_25 [concrete = constants.%P.val.37c]
// CHECK:STDOUT:   %.loc19_15: type = splice_block %P.loc19_15 [concrete = constants.%P.6d4] {
// CHECK:STDOUT:     %P.ref.loc19_10: %P.type = name_ref P, file.%P.decl [concrete = constants.%P.generic]
// CHECK:STDOUT:     %i32.loc19_12: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %P.loc19_15: type = class_type @P, @P(constants.%i32) [concrete = constants.%P.6d4]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %n: %P.6d4 = wrapper_binding n, %Neither.ref
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %n.patt: %pattern_type.94f = value_binding_pattern n [concrete = constants.%n.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %F.ref: %F.type = name_ref F, file.%F.decl [concrete = constants.%F]
// CHECK:STDOUT:   %n.ref: %P.6d4 = name_ref n, %n
// CHECK:STDOUT:   %F.call: init %i32 = call %F.ref(%n.ref)
// CHECK:STDOUT:   return %F.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @P(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc4_11.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc4_11.1 => constants.%T.d9f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @P.Both(constants.%T.d9f) {
// CHECK:STDOUT:   %T => constants.%T.d9f
// CHECK:STDOUT:   %pattern_type.loc4_19.1 => constants.%pattern_type.e6836e.1
// CHECK:STDOUT:   %_.param_patt.loc4_19.3 => constants.%_.param_patt
// CHECK:STDOUT:   %_.patt.loc4_19.3 => constants.%_.patt
// CHECK:STDOUT:   %P.loc4_19.1 => constants.%P.e16
// CHECK:STDOUT:   %.loc4_19.8 => constants.%.ed6
// CHECK:STDOUT:   %pattern_type.loc4_19.2 => constants.%pattern_type.2d5
// CHECK:STDOUT:   %return.param_patt.loc4_19.2 => constants.%return.param_patt.73d
// CHECK:STDOUT:   %return.patt.loc4_19.2 => constants.%return.patt.809
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @P(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc4_11.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc4_11.1 => constants.%i32
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %x.param_patt => constants.%x.param_patt.051
// CHECK:STDOUT:   %x.patt => constants.%x.patt.0f7
// CHECK:STDOUT:   %y.param_patt => constants.%y.param_patt.665
// CHECK:STDOUT:   %y.patt => constants.%y.patt.e18
// CHECK:STDOUT:   %require_complete.loc5 => constants.%complete_type.f8a
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.35f
// CHECK:STDOUT:   %.loc7_1.14 => constants.%.434
// CHECK:STDOUT:   %struct_type.discriminant.payload => constants.%struct_type.discriminant.payload.6f3
// CHECK:STDOUT:   %complete_type.loc7_1.2 => constants.%complete_type.15f
// CHECK:STDOUT:   %P.Both.type => constants.%P.Both.type.a84
// CHECK:STDOUT:   %P.Both => constants.%P.Both.c61
// CHECK:STDOUT:   %P => constants.%P.6d4
// CHECK:STDOUT:   %require_complete.loc7 => constants.%complete_type.15f
// CHECK:STDOUT:   %uninit.loc7_1.2 => constants.%uninit.e1a
// CHECK:STDOUT:   %P.val => constants.%P.val.37c
// CHECK:STDOUT:   %.loc7_1.15 => constants.%.195
// CHECK:STDOUT: }
// CHECK:STDOUT:
