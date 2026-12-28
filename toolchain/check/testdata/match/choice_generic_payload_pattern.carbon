// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/match/choice_generic_payload_pattern.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/match/choice_generic_payload_pattern.carbon

// Payload destructuring on specifics of generic choices (W5-S3c,
// fork/w5-s3/plan.md §3 S3c) — everything past the S3b minimal pin
// (choice/generic_payload.carbon's destructure subfile): multi-parameter
// payloads resolved per specific, guards composing with payload bindings,
// substituted binding conversions (risk label R-7), imported generics, and
// the R-8 counterpart — destructuring from a SYMBOLIC payload tuple inside
// a generic body. Every positive match here is exhaustive without
// `default`: S2e's coverage analysis records a destructuring arm as
// covering its alternative (coverage is by alternative index, not pattern
// shape — see the recording in handle_match.cpp's `MatchCase`).

// --- multi.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
// Multi-parameter payload destructuring on concrete specifics: one
// subpattern per declared parameter, positionally, against the SUBSTITUTED
// payload tuple — `(i32, i32)` for `Pair(i32)` and `(i64, i64)` for
// `Pair(i64)`, resolved through `GetChoicePayloadInfo`'s specific-resolved
// reads at both the case check (arity) and the bind pass (element
// extraction).
choice Pair(T: type) {
  Both(x: T, y: T),
  Neither
}

fn Sum32(p: Pair(i32)) -> i32 {
  match (p) {
    case .Both(x: i32, y: i32) => { return x + y; }
    case .Neither => { return 0; }
  }
  // Unreachable: every arm returns.
  return -1;
}

fn Sum64(p: Pair(i64)) -> i64 {
  match (p) {
    case .Both(x: i64, y: i64) => { return x + y; }
    case .Neither => { return 0; }
  }
  // Unreachable: every arm returns.
  return -1;
}

fn Run() -> i32 {
  let a: Pair(i32) = Pair(i32).Both(1, 2);
  let b: Pair(i64) = Pair(i64).Both(3, 4);
  if (Sum64(b) != 7) {
    return 1;
  }
  return Sum32(a) - 3;
}
//@dump-sem-ir-end

// --- guard.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
// A guard on a payload-destructuring arm of a specific scrutinee (S2d
// composing with S3b's parameterized table rows): the arm's test compares
// the discriminant, the bind pass extracts the substituted payload and
// initializes `v`, and only then does the guard evaluate — with `v` in
// scope. A failed guard falls through to the unguarded `.Some` arm. The
// guarded arm contributes nothing to coverage, so exhaustiveness rests on
// the unguarded `.Some` and `.None` arms alone.
choice Opt(T: type) {
  Some(value: T),
  None
}

fn Sign(o: Opt(i32)) -> i32 {
  match (o) {
    case .Some(v: i32) if (v > 0) => { return v; }
    case .Some(w: i32) => { return w - 1; }
    case .None => { return -10; }
  }
  // Unreachable: every arm returns.
  return -2;
}

fn Run() -> i32 {
  let s: Opt(i32) = Opt(i32).Some(7);
  return Sign(s) - 7;
}
//@dump-sem-ir-end

// --- binding_conversion.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
// Substituted binding conversions (risk label R-7, re-derived for
// specifics): the binding's declared type differs from the substituted
// payload element type, and the bind pass converts per element — `i32`
// payload to `i64` binding through the prelude's `ImplicitAs` — with the
// conversion's temporaries deferred to the arm scope's cleanups
// (`DeferCleanups`, the S2c shape; the concrete precedent is
// choice_payload_multi.carbon). By the bind pass the specific's payload
// tuple is fully concrete, so this rides the same machinery.
choice Opt(T: type) {
  Some(value: T),
  None
}

fn Widen(o: Opt(i32)) -> i64 {
  match (o) {
    case .Some(v: i64) => { return v; }
    case .None => { return -1; }
  }
  // Unreachable: every arm returns.
  return -2;
}

fn Run() -> i32 {
  let s: Opt(i32) = Opt(i32).Some(42);
  if (Widen(s) != 42) {
    return 1;
  }
  return 0;
}
//@dump-sem-ir-end

// --- plib.carbon
library "plib";

choice P(T: type) {
  Both(x: T, y: T),
  Neither
}

// --- use_imported.carbon
library "[[@TEST_NAME]]";

import library "plib";

//@dump-sem-ir-begin
// Destructuring a specific of a generic choice declared in another
// library: the parameterized alternative's table row (name, discriminant
// index, payload field position) arrives through the class import, and the
// importing file resolves the payload region and tuple through the local
// specific (the S3b import path: canonically-minted `CustomLayoutType`
// blocks and constant-carrying alternative bindings), so both the case
// check and the bind pass read specific-resolved types here.
fn Sum(p: P(i32)) -> i32 {
  match (p) {
    case .Both(x: i32, y: i32) => { return x + y; }
    case .Neither => { return 0; }
  }
  // Unreachable: every arm returns.
  return -1;
}

fn Construct() -> i32 {
  let b: P(i32) = P(i32).Both(20, 22);
  return Sum(b) - 42;
}
//@dump-sem-ir-end

// --- symbolic.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
// The R-8 counterpart: destructuring from a SYMBOLIC payload tuple inside
// a generic body. The scrutinee gate's forced completion resolves the
// symbolic specific's definition (the completer's `ClassType` case runs
// `ResolveSpecificDefinition` even for symbolic arguments), so
// `GetChoicePayloadInfo` reads the substituted-but-symbolic payload region
// and tuple — the sentinel-layout `CustomLayoutType` and `(T, T)` — purely
// structurally, and the bind pass emits the element accesses with symbolic
// types. The payload bindings bind values of type `T` without copying
// (`let`-binding semantics); they flow into `Discard` by value for the
// same reason. Exhaustiveness is discharged symbolically too: coverage
// reads the generic's shared alternative table. Only `Call`'s concrete
// instantiation lowers.
choice P(T: type) {
  Both(x: T, y: T),
  Neither
}

fn Discard[U: type](_: U, _: U) {}

fn Classify[T: type](p: P(T)) -> i32 {
  match (p) {
    case .Both(a: T, b: T) => {
      Discard(a, b);
      return 1;
    }
    case .Neither => { return 0; }
  }
  // Unreachable: every arm returns.
  return -1;
}

fn Call(p: P(i32)) -> i32 {
  return Classify(p);
}
//@dump-sem-ir-end

// --- fail_nonexhaustive_payload.carbon
library "[[@TEST_NAME]]";

choice Pair(T: type) {
  Both(x: T, y: T),
  Neither
}

// Coverage is recorded by alternative, not pattern shape: the
// destructuring arm covers exactly `.Both`, so the missing `.Neither` is
// named. (The discharge direction — destructuring arms counting toward
// full coverage — is pinned by the exhaustive positive subfiles above.)
fn F(p: Pair(i32)) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_nonexhaustive_payload.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   match (p) {
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: `match` on choice `Pair(i32)` has no `default` arm and does not
  // CHECK:STDERR:        ·      ┃        cover alternative `.Neither`
  // CHECK:STDERR:        ·      ┃        [MatchNonexhaustive]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  match (p) {
    case .Both(x: i32, y: i32) => { return x + y; }
  }
  return -1;
}

// CHECK:STDOUT: --- multi.carbon = $multi
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen.e58: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Pair.type: type = parameterized_class_name_type @Pair [concrete]
// CHECK:STDOUT:   %Pair.generic: %Pair.type = struct_value () [concrete]
// CHECK:STDOUT:   %Pair.248: type = class_type @Pair, @Pair(%T.d9f) [symbolic]
// CHECK:STDOUT:   %pattern_type.e6836e.1: type = pattern_type %T.d9f [symbolic]
// CHECK:STDOUT:   %x.param_patt.488: %pattern_type.e6836e.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.c5e: %pattern_type.e6836e.1 = wrapper_binding_pattern x, %x.param_patt.488 [symbolic]
// CHECK:STDOUT:   %y.param_patt.dea: %pattern_type.e6836e.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %y.patt.86c: %pattern_type.e6836e.1 = wrapper_binding_pattern y, %y.param_patt.dea [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %require_complete.4b70cb.1: <witness> = require_complete_type %T.d9f [symbolic]
// CHECK:STDOUT:   %tuple.type.39d: type = tuple_type (%T.d9f, %T.d9f) [symbolic]
// CHECK:STDOUT:   %.9275: type = custom_layout_type {size=0, align=0, .Both@0: %tuple.type.39d} [symbolic]
// CHECK:STDOUT:   %struct_type.discriminant.payload.696: type = struct_type {.discriminant: %u1, .payload: %.9275} [symbolic]
// CHECK:STDOUT:   %complete_type.ba8: <witness> = complete_type_witness %struct_type.discriminant.payload.696 [symbolic]
// CHECK:STDOUT:   %struct_type.discriminant: type = struct_type {.discriminant: %u1} [concrete]
// CHECK:STDOUT:   %_.param_patt.79b: %pattern_type.e6836e.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %_.patt.2a8: %pattern_type.e6836e.1 = wrapper_binding_pattern _, %_.param_patt.79b [symbolic]
// CHECK:STDOUT:   %.267: Core.Form = init_form %Pair.248 [symbolic]
// CHECK:STDOUT:   %pattern_type.115: type = pattern_type %Pair.248 [symbolic]
// CHECK:STDOUT:   %return.param_patt.8bc: %pattern_type.115 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.c07: %pattern_type.115 = return_slot_pattern %return.param_patt.8bc, %Pair.248 [symbolic]
// CHECK:STDOUT:   %Pair.Both.type.723: type = fn_type @Pair.Both, @Pair(%T.d9f) [symbolic]
// CHECK:STDOUT:   %Pair.Both.592: %Pair.Both.type.723 = struct_value () [symbolic]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %require_complete.0ab: <witness> = require_complete_type %Pair.248 [symbolic]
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
// CHECK:STDOUT:   %uninit.01b: %.9275 = uninitialized_value [symbolic]
// CHECK:STDOUT:   %Pair.val.466: %Pair.248 = struct_value (%int_0.97a, %uninit.01b) [symbolic]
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
// CHECK:STDOUT:   %Pair.val.143: %Pair.248 = struct_value (%int_1.5c2, %uninit.01b) [symbolic]
// CHECK:STDOUT:   %.4d9: ref %Pair.248 = temporary invalid, %Pair.val.143 [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Pair.e6e: type = class_type @Pair, @Pair(%i32) [concrete]
// CHECK:STDOUT:   %pattern_type.5b1: type = pattern_type %Pair.e6e [concrete]
// CHECK:STDOUT:   %p.param_patt.a28: %pattern_type.5b1 = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt.88b: %pattern_type.5b1 = wrapper_binding_pattern p, %p.param_patt.a28 [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Sum32.type: type = fn_type @Sum32 [concrete]
// CHECK:STDOUT:   %Sum32: %Sum32.type = struct_value () [concrete]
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
// CHECK:STDOUT:   %Pair.Both.type.10a: type = fn_type @Pair.Both, @Pair(%i32) [concrete]
// CHECK:STDOUT:   %Pair.Both.8d2: %Pair.Both.type.10a = struct_value () [concrete]
// CHECK:STDOUT:   %uninit.e1a: %.434 = uninitialized_value [concrete]
// CHECK:STDOUT:   %Pair.val.352: %Pair.e6e = struct_value (%int_1.5c2, %uninit.e1a) [concrete]
// CHECK:STDOUT:   %.252: ref %Pair.e6e = temporary invalid, %Pair.val.352 [concrete]
// CHECK:STDOUT:   %x.patt.16f: %pattern_type.d94 = value_binding_pattern x [concrete]
// CHECK:STDOUT:   %y.patt.ac0: %pattern_type.d94 = value_binding_pattern y [concrete]
// CHECK:STDOUT:   %pattern_type.354: type = pattern_type %tuple.type.35f [concrete]
// CHECK:STDOUT:   %.bcc: %pattern_type.354 = tuple_pattern (%x.patt.16f, %y.patt.ac0) [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %EqWith.type.a25: type = facet_type <@EqWith, @EqWith(Core.IntLiteral)> [concrete]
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
// CHECK:STDOUT:   %AddWith.type.5d6: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.bd5: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.05a(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.339: %Int.as.AddWith.impl.Op.type.bd5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %U.51d: %ImplicitAs.type.7163d0.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %T.51d: %ImplicitAs.type.7163d0.1 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.abf: <witness> = impl_witness imports.%AddWith.impl_witness_table.f9e, @Int.as.AddWith.impl.05a(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.facet.c42: %AddWith.type.5d6 = facet_value %i32, (%AddWith.impl_witness.abf) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.471: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.c42) [concrete]
// CHECK:STDOUT:   %.1f18: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.471, %AddWith.facet.c42 [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.85f: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.05a(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.e4c: %Int.as.AddWith.impl.Op.type.85f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.453: <specific function> = specific_function %Int.as.AddWith.impl.Op.e4c, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.aad: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.310 [concrete]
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
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %Pair.e38: type = class_type @Pair, @Pair(%i64) [concrete]
// CHECK:STDOUT:   %pattern_type.6b2: type = pattern_type %Pair.e38 [concrete]
// CHECK:STDOUT:   %p.param_patt.4d3: %pattern_type.6b2 = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt.613: %pattern_type.6b2 = wrapper_binding_pattern p, %p.param_patt.4d3 [concrete]
// CHECK:STDOUT:   %.baa: Core.Form = init_form %i64 [concrete]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %return.param_patt.e00: %pattern_type.c0e = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.e8c: %pattern_type.c0e = return_slot_pattern %return.param_patt.e00, %i64 [concrete]
// CHECK:STDOUT:   %Sum64.type: type = fn_type @Sum64 [concrete]
// CHECK:STDOUT:   %Sum64: %Sum64.type = struct_value () [concrete]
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
// CHECK:STDOUT:   %Pair.Both.type.409: type = fn_type @Pair.Both, @Pair(%i64) [concrete]
// CHECK:STDOUT:   %Pair.Both.db2: %Pair.Both.type.409 = struct_value () [concrete]
// CHECK:STDOUT:   %uninit.1e4: %.d43 = uninitialized_value [concrete]
// CHECK:STDOUT:   %Pair.val.34a: %Pair.e38 = struct_value (%int_1.5c2, %uninit.1e4) [concrete]
// CHECK:STDOUT:   %.bdf: ref %Pair.e38 = temporary invalid, %Pair.val.34a [concrete]
// CHECK:STDOUT:   %x.patt.059: %pattern_type.c0e = value_binding_pattern x [concrete]
// CHECK:STDOUT:   %y.patt.553: %pattern_type.c0e = value_binding_pattern y [concrete]
// CHECK:STDOUT:   %pattern_type.652: type = pattern_type %tuple.type.fc1 [concrete]
// CHECK:STDOUT:   %.f00: %pattern_type.652 = tuple_pattern (%x.patt.059, %y.patt.553) [concrete]
// CHECK:STDOUT:   %AddWith.type.bdf: type = facet_type <@AddWith, @AddWith(%i64)> [concrete]
// CHECK:STDOUT:   %AddWith.impl_witness.835: <witness> = impl_witness imports.%AddWith.impl_witness_table.f9e, @Int.as.AddWith.impl.05a(%int_64) [concrete]
// CHECK:STDOUT:   %AddWith.facet.46f: %AddWith.type.bdf = facet_value %i64, (%AddWith.impl_witness.835) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.88d: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i64, %AddWith.facet.46f) [concrete]
// CHECK:STDOUT:   %.409: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.88d, %AddWith.facet.46f [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.6fb: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.05a(%int_64) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.615: %Int.as.AddWith.impl.Op.type.6fb = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.521: <specific function> = specific_function %Int.as.AddWith.impl.Op.615, @Int.as.AddWith.impl.Op.1(%int_64) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.352: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_64) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.864: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.352) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.6b9: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet.864) [concrete]
// CHECK:STDOUT:   %.b6d: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.6b9, %ImplicitAs.facet.864 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.125: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.125 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.491: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_64) [concrete]
// CHECK:STDOUT:   %bound_method.b36: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87 [concrete]
// CHECK:STDOUT:   %int_0.b72: %i64 = int_value 0 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.225: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e [concrete]
// CHECK:STDOUT:   %bound_method.671: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87 [concrete]
// CHECK:STDOUT:   %int_-1.eb4: %i64 = int_value -1 [concrete]
// CHECK:STDOUT:   %Run.type: type = fn_type @Run [concrete]
// CHECK:STDOUT:   %Run: %Run.type = struct_value () [concrete]
// CHECK:STDOUT:   %a.patt.756: %pattern_type.5b1 = value_binding_pattern a [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %_.param_patt.477: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %_.patt.493: %pattern_type.d94 = wrapper_binding_pattern _, %_.param_patt.477 [concrete]
// CHECK:STDOUT:   %.8e1: Core.Form = init_form %Pair.e6e [concrete]
// CHECK:STDOUT:   %return.param_patt.3b7: %pattern_type.5b1 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.0d7: %pattern_type.5b1 = return_slot_pattern %return.param_patt.3b7, %Pair.e6e [concrete]
// CHECK:STDOUT:   %Pair.Both.specific_fn.e4f: <specific function> = specific_function %Pair.Both.8d2, @Pair.Both(%i32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.93f: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.7df: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %b.patt.d16: %pattern_type.6b2 = value_binding_pattern b [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %int_4.0c1: Core.IntLiteral = int_value 4 [concrete]
// CHECK:STDOUT:   %_.param_patt.e18: %pattern_type.c0e = value_param_pattern [concrete]
// CHECK:STDOUT:   %_.patt.3a8: %pattern_type.c0e = wrapper_binding_pattern _, %_.param_patt.e18 [concrete]
// CHECK:STDOUT:   %.90f: Core.Form = init_form %Pair.e38 [concrete]
// CHECK:STDOUT:   %return.param_patt.092: %pattern_type.6b2 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.e8d: %pattern_type.6b2 = return_slot_pattern %return.param_patt.092, %Pair.e38 [concrete]
// CHECK:STDOUT:   %Pair.Both.specific_fn.ac5: <specific function> = specific_function %Pair.Both.db2, @Pair.Both(%i64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.a72: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e [concrete]
// CHECK:STDOUT:   %bound_method.2a1: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87 [concrete]
// CHECK:STDOUT:   %int_3.dc6: %i64 = int_value 3 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5f4: <bound method> = bound_method %int_4.0c1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e [concrete]
// CHECK:STDOUT:   %bound_method.bb4: <bound method> = bound_method %int_4.0c1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87 [concrete]
// CHECK:STDOUT:   %int_4.ff1: %i64 = int_value 4 [concrete]
// CHECK:STDOUT:   %int_7.29f: Core.IntLiteral = int_value 7 [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.type.12e310.1: type = fn_type @Int.as.EqWith.impl.NotEqual.3, @Int.as.EqWith.impl.959(%N, %T.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.09be3b.1: %Int.as.EqWith.impl.NotEqual.type.12e310.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.type.12e310.2: type = fn_type @Int.as.EqWith.impl.NotEqual.4, @Int.as.EqWith.impl.959(%N, %T.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.09be3b.2: %Int.as.EqWith.impl.NotEqual.type.12e310.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.8d4: <witness> = impl_witness imports.%EqWith.impl_witness_table.8be, @Int.as.EqWith.impl.959(%int_64, %ImplicitAs.facet.864) [concrete]
// CHECK:STDOUT:   %EqWith.facet.381: %EqWith.type.a25 = facet_value %i64, (%EqWith.impl_witness.8d4) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type.11e: type = fn_type @EqWith.WithSelf.NotEqual, @EqWith.WithSelf(Core.IntLiteral, %EqWith.facet.381) [concrete]
// CHECK:STDOUT:   %.f67: type = fn_type_with_self_type %EqWith.WithSelf.NotEqual.type.11e, %EqWith.facet.381 [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.type.ca8b6e.1: type = fn_type @Int.as.EqWith.impl.NotEqual.4, @Int.as.EqWith.impl.959(%int_64, %ImplicitAs.facet.864) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.d9f7af.1: %Int.as.EqWith.impl.NotEqual.type.ca8b6e.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.type.ca8b6e.2: type = fn_type @Int.as.EqWith.impl.NotEqual.3, @Int.as.EqWith.impl.959(%int_64, %ImplicitAs.facet.864) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.d9f7af.2: %Int.as.EqWith.impl.NotEqual.type.ca8b6e.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.specific_fn.6df0ce.1: <specific function> = specific_function %Int.as.EqWith.impl.NotEqual.d9f7af.2, @Int.as.EqWith.impl.NotEqual.3(%int_64, %ImplicitAs.facet.864) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.specific_fn.6df0ce.2: <specific function> = specific_function %Int.as.EqWith.impl.NotEqual.d9f7af.1, @Int.as.EqWith.impl.NotEqual.4(%int_64, %ImplicitAs.facet.864) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.45d: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e [concrete]
// CHECK:STDOUT:   %bound_method.b26: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87 [concrete]
// CHECK:STDOUT:   %int_7.240: %i64 = int_value 7 [concrete]
// CHECK:STDOUT:   %SubWith.type.4af: type = facet_type <@SubWith, @SubWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.71af51.1: type = fn_type @Int.as.SubWith.impl.Op.2, @Int.as.SubWith.impl.393(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.e9451c.1: %Int.as.SubWith.impl.Op.type.71af51.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.71af51.2: type = fn_type @Int.as.SubWith.impl.Op.3, @Int.as.SubWith.impl.393(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.e9451c.2: %Int.as.SubWith.impl.Op.type.71af51.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubWith.impl_witness.ddd: <witness> = impl_witness imports.%SubWith.impl_witness_table.cfe, @Int.as.SubWith.impl.393(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %SubWith.facet.962: %SubWith.type.4af = facet_value %i32, (%SubWith.impl_witness.ddd) [concrete]
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type.a2a: type = fn_type @SubWith.WithSelf.Op, @SubWith.WithSelf(Core.IntLiteral, %SubWith.facet.962) [concrete]
// CHECK:STDOUT:   %.2e1: type = fn_type_with_self_type %SubWith.WithSelf.Op.type.a2a, %SubWith.facet.962 [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.1d0fca.1: type = fn_type @Int.as.SubWith.impl.Op.3, @Int.as.SubWith.impl.393(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.f0c2ea.1: %Int.as.SubWith.impl.Op.type.1d0fca.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.1d0fca.2: type = fn_type @Int.as.SubWith.impl.Op.2, @Int.as.SubWith.impl.393(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.f0c2ea.2: %Int.as.SubWith.impl.Op.type.1d0fca.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn.ea7552.1: <specific function> = specific_function %Int.as.SubWith.impl.Op.f0c2ea.2, @Int.as.SubWith.impl.Op.2(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn.ea7552.2: <specific function> = specific_function %Int.as.SubWith.impl.Op.f0c2ea.1, @Int.as.SubWith.impl.Op.3(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.345: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.09c: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_3.9f3: %i32 = int_value 3 [concrete]
// CHECK:STDOUT:   %Pair.val.895: %Pair.e6e = struct_value (%int_0.97a, %uninit.e1a) [concrete]
// CHECK:STDOUT:   %Pair.val.0f3: %Pair.e38 = struct_value (%int_0.97a, %uninit.1e4) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.6b52: @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op.type (%UInt.as.Copy.impl.Op.type.d31) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op (constants.%UInt.as.Copy.impl.Op.97e)]
// CHECK:STDOUT:   %Copy.impl_witness_table.bb0 = impl_witness_table (%Core.import_ref.6b52), @UInt.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT:   %Core.import_ref.770450.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.622: @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.bd5) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.339)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.f9e = impl_witness_table (%Core.import_ref.770450.1, %Core.import_ref.622), @Int.as.AddWith.impl.05a [concrete]
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.abd = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9009: %Core.IntLiteral.as.Negate.impl.Op.type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %Negate.impl_witness_table = impl_witness_table (%Core.import_ref.abd, %Core.import_ref.9009), @Core.IntLiteral.as.Negate.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.120 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.0cb: @Int.as.EqWith.impl.959.%Int.as.EqWith.impl.NotEqual.type.2 (%Int.as.EqWith.impl.NotEqual.type.12e310.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.959.%Int.as.EqWith.impl.NotEqual.2 (constants.%Int.as.EqWith.impl.NotEqual.09be3b.1)]
// CHECK:STDOUT:   %EqWith.impl_witness_table.8be = impl_witness_table (%Core.import_ref.120, %Core.import_ref.0cb), @Int.as.EqWith.impl.959 [concrete]
// CHECK:STDOUT:   %Core.NotEqual.7e1: @Int.as.EqWith.impl.959.%Int.as.EqWith.impl.NotEqual.type.1 (%Int.as.EqWith.impl.NotEqual.type.12e310.2) = import_ref Core//prelude/types/int, NotEqual, loaded [symbolic = @Int.as.EqWith.impl.959.%Int.as.EqWith.impl.NotEqual.1 (constants.%Int.as.EqWith.impl.NotEqual.09be3b.2)]
// CHECK:STDOUT:   %Core.import_ref.770450.5 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.62c: @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.type.2 (%Int.as.SubWith.impl.Op.type.71af51.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.2 (constants.%Int.as.SubWith.impl.Op.e9451c.1)]
// CHECK:STDOUT:   %SubWith.impl_witness_table.cfe = impl_witness_table (%Core.import_ref.770450.5, %Core.import_ref.62c), @Int.as.SubWith.impl.393 [concrete]
// CHECK:STDOUT:   %Core.Op.21a: @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.type.1 (%Int.as.SubWith.impl.Op.type.71af51.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.1 (constants.%Int.as.SubWith.impl.Op.e9451c.2)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %Pair.Both.decl: @Pair.%Pair.Both.type (%Pair.Both.type.723) = fn_decl @Pair.Both [symbolic = @Pair.%Pair.Both (constants.%Pair.Both.592)] {
// CHECK:STDOUT:     %_.param_patt.loc10_22.1: @Pair.Both.%pattern_type.loc10_22.1 (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %_.param_patt.loc10_22.3 (constants.%_.param_patt.79b)]
// CHECK:STDOUT:     %_.patt.loc10_22.1: @Pair.Both.%pattern_type.loc10_22.1 (%pattern_type.e6836e.1) = wrapper_binding_pattern _, %_.param_patt.loc10_22.1 [symbolic = %_.patt.loc10_22.3 (constants.%_.patt.2a8)]
// CHECK:STDOUT:     %_.param_patt.loc10_22.2: @Pair.Both.%pattern_type.loc10_22.1 (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %_.param_patt.loc10_22.3 (constants.%_.param_patt.79b)]
// CHECK:STDOUT:     %_.patt.loc10_22.2: @Pair.Both.%pattern_type.loc10_22.1 (%pattern_type.e6836e.1) = wrapper_binding_pattern _, %_.param_patt.loc10_22.2 [symbolic = %_.patt.loc10_22.3 (constants.%_.patt.2a8)]
// CHECK:STDOUT:     %return.param_patt.loc10_22.1: @Pair.Both.%pattern_type.loc10_22.2 (%pattern_type.115) = out_param_pattern [symbolic = %return.param_patt.loc10_22.2 (constants.%return.param_patt.8bc)]
// CHECK:STDOUT:     %return.patt.loc10_22.1: @Pair.Both.%pattern_type.loc10_22.2 (%pattern_type.115) = return_slot_pattern %return.param_patt.loc10_22.1, %Pair.loc10_22.2 [symbolic = %return.patt.loc10_22.2 (constants.%return.patt.c07)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Pair.loc10_22.2: type = class_type @Pair, @Pair(constants.%T.d9f) [symbolic = %Pair.loc10_22.1 (constants.%Pair.248)]
// CHECK:STDOUT:     %.loc10_22.11: Core.Form = init_form %Pair.loc10_22.2 [symbolic = %.loc10_22.9 (constants.%.267)]
// CHECK:STDOUT:     %_.param.loc10_22.1: @Pair.Both.%T (%T.d9f) = value_param call_param0
// CHECK:STDOUT:     %_.loc10_22.1: @Pair.Both.%T (%T.d9f) = wrapper_binding _, %_.param.loc10_22.1
// CHECK:STDOUT:     %_.param.loc10_22.2: @Pair.Both.%T (%T.d9f) = value_param call_param1
// CHECK:STDOUT:     %_.loc10_22.2: @Pair.Both.%T (%T.d9f) = wrapper_binding _, %_.param.loc10_22.2
// CHECK:STDOUT:     %return.param: ref @Pair.Both.%Pair.loc10_22.1 (%Pair.248) = out_param call_param2
// CHECK:STDOUT:     %return: ref @Pair.Both.%Pair.loc10_22.1 (%Pair.248) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Pair.decl: %Pair.type = class_decl @Pair [concrete = constants.%Pair.generic] {
// CHECK:STDOUT:     %T.patt.loc10_14.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc10_14.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc10_16.1: type = splice_block %.loc10_16.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %.loc10_16.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc10_14.2: type = symbolic_binding T, 0 [symbolic = %T.loc10_14.1 (constants.%T.d9f)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Sum32.decl: %Sum32.type = fn_decl @Sum32 [concrete = constants.%Sum32] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.5b1 = value_param_pattern [concrete = constants.%p.param_patt.a28]
// CHECK:STDOUT:     %p.patt: %pattern_type.5b1 = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt.88b]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc15_27 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc15_27: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc15_27: Core.Form = init_form %i32.loc15_27 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %p.param: %Pair.e6e = value_param call_param0
// CHECK:STDOUT:     %.loc15_21: type = splice_block %Pair [concrete = constants.%Pair.e6e] {
// CHECK:STDOUT:       %Pair.ref: %Pair.type = name_ref Pair, file.%Pair.decl [concrete = constants.%Pair.generic]
// CHECK:STDOUT:       %i32.loc15_18: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %Pair: type = class_type @Pair, @Pair(constants.%i32) [concrete = constants.%Pair.e6e]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %Pair.e6e = wrapper_binding p, %p.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Sum64.decl: %Sum64.type = fn_decl @Sum64 [concrete = constants.%Sum64] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.6b2 = value_param_pattern [concrete = constants.%p.param_patt.4d3]
// CHECK:STDOUT:     %p.patt: %pattern_type.6b2 = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt.613]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.c0e = out_param_pattern [concrete = constants.%return.param_patt.e00]
// CHECK:STDOUT:     %return.patt: %pattern_type.c0e = return_slot_pattern %return.param_patt, %i64.loc24_27 [concrete = constants.%return.patt.e8c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i64.loc24_27: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %.loc24_27: Core.Form = init_form %i64.loc24_27 [concrete = constants.%.baa]
// CHECK:STDOUT:     %p.param: %Pair.e38 = value_param call_param0
// CHECK:STDOUT:     %.loc24_21: type = splice_block %Pair [concrete = constants.%Pair.e38] {
// CHECK:STDOUT:       %Pair.ref: %Pair.type = name_ref Pair, file.%Pair.decl [concrete = constants.%Pair.generic]
// CHECK:STDOUT:       %i64.loc24_18: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:       %Pair: type = class_type @Pair, @Pair(constants.%i64) [concrete = constants.%Pair.e38]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %Pair.e38 = wrapper_binding p, %p.param
// CHECK:STDOUT:     %return.param: ref %i64 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i64 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Run.decl: %Run.type = fn_decl @Run [concrete = constants.%Run] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc33 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc33: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc33: Core.Form = init_form %i32.loc33 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @Pair(%T.loc10_14.2: type) {
// CHECK:STDOUT:   %T.patt.loc10_14.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc10_14.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc10_14.1: type = symbolic_binding T, 0 [symbolic = %T.loc10_14.1 (constants.%T.d9f)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc10_14.1 [symbolic = %pattern_type (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %x.param_patt: @Pair.%pattern_type (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %x.param_patt (constants.%x.param_patt.488)]
// CHECK:STDOUT:   %x.patt: @Pair.%pattern_type (%pattern_type.e6836e.1) = wrapper_binding_pattern x, %x.param_patt [symbolic = %x.patt (constants.%x.patt.c5e)]
// CHECK:STDOUT:   %y.param_patt: @Pair.%pattern_type (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %y.param_patt (constants.%y.param_patt.dea)]
// CHECK:STDOUT:   %y.patt: @Pair.%pattern_type (%pattern_type.e6836e.1) = wrapper_binding_pattern y, %y.param_patt [symbolic = %y.patt (constants.%y.patt.86c)]
// CHECK:STDOUT:   %require_complete.loc11: <witness> = require_complete_type %T.loc10_14.1 [symbolic = %require_complete.loc11 (constants.%require_complete.4b70cb.1)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T.loc10_14.1, %T.loc10_14.1) [symbolic = %tuple.type (constants.%tuple.type.39d)]
// CHECK:STDOUT:   %.loc13_1.14: type = custom_layout_type {size=0, align=0, .Both@0: @Pair.%tuple.type (%tuple.type.39d)} [symbolic = %.loc13_1.14 (constants.%.9275)]
// CHECK:STDOUT:   %struct_type.discriminant.payload: type = struct_type {.discriminant: %u1, .payload: @Pair.%.loc13_1.14 (%.9275)} [symbolic = %struct_type.discriminant.payload (constants.%struct_type.discriminant.payload.696)]
// CHECK:STDOUT:   %complete_type.loc13_1.2: <witness> = complete_type_witness %struct_type.discriminant.payload [symbolic = %complete_type.loc13_1.2 (constants.%complete_type.ba8)]
// CHECK:STDOUT:   %Pair.Both.type: type = fn_type @Pair.Both, @Pair(%T.loc10_14.1) [symbolic = %Pair.Both.type (constants.%Pair.Both.type.723)]
// CHECK:STDOUT:   %Pair.Both: @Pair.%Pair.Both.type (%Pair.Both.type.723) = struct_value () [symbolic = %Pair.Both (constants.%Pair.Both.592)]
// CHECK:STDOUT:   %Pair: type = class_type @Pair, @Pair(%T.loc10_14.1) [symbolic = %Pair (constants.%Pair.248)]
// CHECK:STDOUT:   %require_complete.loc13: <witness> = require_complete_type %Pair [symbolic = %require_complete.loc13 (constants.%require_complete.0ab)]
// CHECK:STDOUT:   %uninit.loc13_1.2: @Pair.%.loc13_1.14 (%.9275) = uninitialized_value [symbolic = %uninit.loc13_1.2 (constants.%uninit.01b)]
// CHECK:STDOUT:   %Pair.val: @Pair.%Pair (%Pair.248) = struct_value (constants.%int_1.5c2, %uninit.loc13_1.2) [symbolic = %Pair.val (constants.%Pair.val.143)]
// CHECK:STDOUT:   %.loc13_1.15: ref @Pair.%Pair (%Pair.248) = temporary invalid, %Pair.val [symbolic = %.loc13_1.15 (constants.%.4d9)]
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     %x.param: @Pair.%T.loc10_14.1 (%T.d9f) = value_param call_param0
// CHECK:STDOUT:     %T.ref.loc11_11: type = name_ref T, %T.loc10_14.2 [symbolic = %T.loc10_14.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %x: @Pair.%T.loc10_14.1 (%T.d9f) = wrapper_binding x, %x.param
// CHECK:STDOUT:     %y.param: @Pair.%T.loc10_14.1 (%T.d9f) = value_param call_param1
// CHECK:STDOUT:     %T.ref.loc11_17: type = name_ref T, %T.loc10_14.2 [symbolic = %T.loc10_14.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %y: @Pair.%T.loc10_14.1 (%T.d9f) = wrapper_binding y, %y.param
// CHECK:STDOUT:     %.loc13_1.1: type = custom_layout_type {size=0, align=0, .Both@0: %tuple.type.39d} [symbolic = %.loc13_1.14 (constants.%.9275)]
// CHECK:STDOUT:     %complete_type.loc13_1.1: <witness> = complete_type_witness constants.%struct_type.discriminant.payload.696 [symbolic = %complete_type.loc13_1.2 (constants.%complete_type.ba8)]
// CHECK:STDOUT:     %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem0.loc13_1.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:     %bound_method.loc13_1.1: <bound method> = bound_method %int_1, %impl.elem0.loc13_1.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:     %specific_fn.loc13_1.1: <specific function> = specific_function %impl.elem0.loc13_1.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:     %bound_method.loc13_1.2: <bound method> = bound_method %int_1, %specific_fn.loc13_1.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc13_1.2(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc13_1.2: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc13_1.3: %u1 = converted %int_1, %.loc13_1.2 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc13_1.4: %struct_type.discriminant = struct_literal (%.loc13_1.3) [concrete = constants.%struct]
// CHECK:STDOUT:     %impl.elem0.loc13_1.2: %.b74 = impl_witness_access constants.%Copy.impl_witness.dff, element0 [concrete = constants.%UInt.as.Copy.impl.Op.028]
// CHECK:STDOUT:     %bound_method.loc13_1.3: <bound method> = bound_method %.loc13_1.3, %impl.elem0.loc13_1.2 [concrete = constants.%UInt.as.Copy.impl.Op.bound]
// CHECK:STDOUT:     %specific_fn.loc13_1.2: <specific function> = specific_function %impl.elem0.loc13_1.2, @UInt.as.Copy.impl.Op(constants.%int_1.5b8) [concrete = constants.%UInt.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc13_1.4: <bound method> = bound_method %.loc13_1.3, %specific_fn.loc13_1.2 [concrete = constants.%bound_method.357]
// CHECK:STDOUT:     %UInt.as.Copy.impl.Op.call: init %u1 = call %bound_method.loc13_1.4(%.loc13_1.3) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc13_1.5: ref @Pair.%Pair (%Pair.248) = temporary_storage
// CHECK:STDOUT:     %.loc13_1.6: ref %u1 = class_element_access %.loc13_1.5, element0
// CHECK:STDOUT:     %.loc13_1.7: init %u1 to %.loc13_1.6 = in_place_init %UInt.as.Copy.impl.Op.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc13_1.8: ref @Pair.%.loc13_1.14 (%.9275) = class_element_access %.loc13_1.5, element1
// CHECK:STDOUT:     %uninit.loc13_1.1: @Pair.%.loc13_1.14 (%.9275) = uninitialized_value [symbolic = %uninit.loc13_1.2 (constants.%uninit.01b)]
// CHECK:STDOUT:     %.loc13_1.9: init @Pair.%.loc13_1.14 (%.9275) to %.loc13_1.8 = in_place_init %uninit.loc13_1.1 [symbolic = %uninit.loc13_1.2 (constants.%uninit.01b)]
// CHECK:STDOUT:     %.loc13_1.10: init @Pair.%Pair (%Pair.248) to %.loc13_1.5 = class_init (%.loc13_1.7, %.loc13_1.9) [symbolic = %Pair.val (constants.%Pair.val.143)]
// CHECK:STDOUT:     %.loc13_1.11: init @Pair.%Pair (%Pair.248) = converted %.loc13_1.4, %.loc13_1.10 [symbolic = %Pair.val (constants.%Pair.val.143)]
// CHECK:STDOUT:     %.loc13_1.12: ref @Pair.%Pair (%Pair.248) = temporary %.loc13_1.5, %.loc13_1.11 [symbolic = %.loc13_1.15 (constants.%.4d9)]
// CHECK:STDOUT:     %.loc13_1.13: @Pair.%Pair (%Pair.248) = acquire_value %.loc13_1.12 [symbolic = %Pair.val (constants.%Pair.val.143)]
// CHECK:STDOUT:     %Neither: @Pair.%Pair (%Pair.248) = alias_binding Neither, %.loc13_1.13 [symbolic = %Pair.val (constants.%Pair.val.143)]
// CHECK:STDOUT:     complete_type_witness = %complete_type.loc13_1.1
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%Pair.248
// CHECK:STDOUT:     .T = <poisoned>
// CHECK:STDOUT:     .Both = generated.%Pair.Both.decl
// CHECK:STDOUT:     .Neither = %Neither
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Pair.Both(@Pair.%T.loc10_14.2: type) {
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0 [symbolic = %T (constants.%T.d9f)]
// CHECK:STDOUT:   %pattern_type.loc10_22.1: type = pattern_type %T [symbolic = %pattern_type.loc10_22.1 (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %_.param_patt.loc10_22.3: @Pair.Both.%pattern_type.loc10_22.1 (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %_.param_patt.loc10_22.3 (constants.%_.param_patt.79b)]
// CHECK:STDOUT:   %_.patt.loc10_22.3: @Pair.Both.%pattern_type.loc10_22.1 (%pattern_type.e6836e.1) = wrapper_binding_pattern _, %_.param_patt.loc10_22.3 [symbolic = %_.patt.loc10_22.3 (constants.%_.patt.2a8)]
// CHECK:STDOUT:   %Pair.loc10_22.1: type = class_type @Pair, @Pair(%T) [symbolic = %Pair.loc10_22.1 (constants.%Pair.248)]
// CHECK:STDOUT:   %.loc10_22.9: Core.Form = init_form %Pair.loc10_22.1 [symbolic = %.loc10_22.9 (constants.%.267)]
// CHECK:STDOUT:   %pattern_type.loc10_22.2: type = pattern_type %Pair.loc10_22.1 [symbolic = %pattern_type.loc10_22.2 (constants.%pattern_type.115)]
// CHECK:STDOUT:   %return.param_patt.loc10_22.2: @Pair.Both.%pattern_type.loc10_22.2 (%pattern_type.115) = out_param_pattern [symbolic = %return.param_patt.loc10_22.2 (constants.%return.param_patt.8bc)]
// CHECK:STDOUT:   %return.patt.loc10_22.2: @Pair.Both.%pattern_type.loc10_22.2 (%pattern_type.115) = return_slot_pattern %return.param_patt.loc10_22.2, %Pair.loc10_22.1 [symbolic = %return.patt.loc10_22.2 (constants.%return.patt.c07)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc10_22.1: <witness> = require_complete_type %T [symbolic = %require_complete.loc10_22.1 (constants.%require_complete.4b70cb.1)]
// CHECK:STDOUT:   %require_complete.loc10_22.2: <witness> = require_complete_type %Pair.loc10_22.1 [symbolic = %require_complete.loc10_22.2 (constants.%require_complete.0ab)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T, %T) [symbolic = %tuple.type (constants.%tuple.type.39d)]
// CHECK:STDOUT:   %.loc10_22.10: type = custom_layout_type {size=0, align=0, .Both@0: @Pair.Both.%tuple.type (%tuple.type.39d)} [symbolic = %.loc10_22.10 (constants.%.9275)]
// CHECK:STDOUT:   %uninit.loc10_22.2: @Pair.Both.%.loc10_22.10 (%.9275) = uninitialized_value [symbolic = %uninit.loc10_22.2 (constants.%uninit.01b)]
// CHECK:STDOUT:   %Pair.val: @Pair.Both.%Pair.loc10_22.1 (%Pair.248) = struct_value (constants.%int_0.97a, %uninit.loc10_22.2) [symbolic = %Pair.val (constants.%Pair.val.466)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%_.param.loc10_22.1: @Pair.Both.%T (%T.d9f), %_.param.loc10_22.2: @Pair.Both.%T (%T.d9f)) -> out %return.param: @Pair.Both.%Pair.loc10_22.1 (%Pair.248) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %.loc10_22.1: ref %u1 = class_element_access %return.param, element0
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:     %bound_method.loc10_22.1: <bound method> = bound_method %int_0, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:     %bound_method.loc10_22.2: <bound method> = bound_method %int_0, %specific_fn [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc10_22.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc10_22.2: init %u1 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc10_22.3: init %u1 to %.loc10_22.1 = in_place_init %.loc10_22.2 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc10_22.4: ref @Pair.Both.%.loc10_22.10 (%.9275) = class_element_access %return.param, element1
// CHECK:STDOUT:     %.loc10_22.5: ref @Pair.Both.%tuple.type (%tuple.type.39d) = class_element_access %.loc10_22.4, element0
// CHECK:STDOUT:     %.loc11_19.1: init @Pair.Both.%tuple.type (%tuple.type.39d) to %.loc10_22.5 = tuple_init (%_.param.loc10_22.1, %_.param.loc10_22.2)
// CHECK:STDOUT:     %uninit.loc10_22.1: @Pair.Both.%.loc10_22.10 (%.9275) = uninitialized_value [symbolic = %uninit.loc10_22.2 (constants.%uninit.01b)]
// CHECK:STDOUT:     %.loc10_22.6: init @Pair.Both.%.loc10_22.10 (%.9275) to %.loc10_22.4 = in_place_init %uninit.loc10_22.1 [symbolic = %uninit.loc10_22.2 (constants.%uninit.01b)]
// CHECK:STDOUT:     %.loc10_22.7: init @Pair.Both.%Pair.loc10_22.1 (%Pair.248) to %return.param = class_init (%.loc10_22.3, %.loc10_22.6) [symbolic = %Pair.val (constants.%Pair.val.466)]
// CHECK:STDOUT:     %.loc10_22.8: init @Pair.Both.%Pair.loc10_22.1 (%Pair.248) = update_init %.loc10_22.7, %.loc11_19.1
// CHECK:STDOUT:     %tuple.elem0: ref @Pair.Both.%T (%T.d9f) = tuple_access %.loc10_22.5, element0
// CHECK:STDOUT:     %.loc11_19.2: init @Pair.Both.%T (%T.d9f) to %tuple.elem0 = in_place_init %_.param.loc10_22.1
// CHECK:STDOUT:     %tuple.elem1: ref @Pair.Both.%T (%T.d9f) = tuple_access %.loc10_22.5, element1
// CHECK:STDOUT:     %.loc11_19.3: init @Pair.Both.%T (%T.d9f) to %tuple.elem1 = in_place_init %_.param.loc10_22.2
// CHECK:STDOUT:     return %.loc10_22.8 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Sum32(%p.param: %Pair.e6e) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %Pair.e6e = name_ref p, %p
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %x.patt: %pattern_type.d94 = value_binding_pattern x [concrete = constants.%x.patt.16f]
// CHECK:STDOUT:     %y.patt: %pattern_type.d94 = value_binding_pattern y [concrete = constants.%y.patt.ac0]
// CHECK:STDOUT:     %.loc17_30: %pattern_type.354 = tuple_pattern (%x.patt, %y.patt) [concrete = constants.%.bcc]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc17: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc17_32.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc17_32.1: <bound method> = bound_method %int_0.loc17, %impl.elem0.loc17_32.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:   %specific_fn.loc17_32.1: <specific function> = specific_function %impl.elem0.loc17_32.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc17_32.2: <bound method> = bound_method %int_0.loc17, %specific_fn.loc17_32.1 [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc17: init %u1 = call %bound_method.loc17_32.2(%int_0.loc17) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc17_32.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc17 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc17_32.2: %u1 = converted %int_0.loc17, %.loc17_32.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc17_32.3: ref %u1 = class_element_access %p.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc17_32.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc17_32.3: <bound method> = bound_method %.loc17_32.2, %impl.elem0.loc17_32.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.fd1]
// CHECK:STDOUT:   %specific_fn.loc17_32.2: <specific function> = specific_function %impl.elem0.loc17_32.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc17_32.4: <bound method> = bound_method %.loc17_32.2, %specific_fn.loc17_32.2 [concrete = constants.%bound_method.c5d]
// CHECK:STDOUT:   %.loc17_32.4: %u1 = acquire_value %.loc17_32.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc17: init bool = call %bound_method.loc17_32.4(%.loc17_32.2, %.loc17_32.4)
// CHECK:STDOUT:   %.loc17_32.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc17
// CHECK:STDOUT:   %.loc17_32.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc17, %.loc17_32.5
// CHECK:STDOUT:   if %.loc17_32.6 br !match.case.then.loc17 else br !match.case.else.loc17
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc17:
// CHECK:STDOUT:   %.loc17_32.7: ref %.434 = class_element_access %p.ref, element1
// CHECK:STDOUT:   %.loc17_32.8: ref %tuple.type.35f = class_element_access %.loc17_32.7, element0
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %.loc17_32.8, element0
// CHECK:STDOUT:   %tuple.elem1: ref %i32 = tuple_access %.loc17_32.8, element1
// CHECK:STDOUT:   %.loc17_32.9: %i32 = acquire_value %tuple.elem0
// CHECK:STDOUT:   %i32.loc17_19: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %x: %i32 = wrapper_binding x, %.loc17_32.9
// CHECK:STDOUT:   %.loc17_32.10: %i32 = acquire_value %tuple.elem1
// CHECK:STDOUT:   %i32.loc17_27: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %y: %i32 = wrapper_binding y, %.loc17_32.10
// CHECK:STDOUT:   %x.ref: %i32 = name_ref x, %x
// CHECK:STDOUT:   %y.ref: %i32 = name_ref y, %y
// CHECK:STDOUT:   %impl.elem1.loc17: %.1f18 = impl_witness_access constants.%AddWith.impl_witness.abf, element1 [concrete = constants.%Int.as.AddWith.impl.Op.e4c]
// CHECK:STDOUT:   %bound_method.loc17_46.1: <bound method> = bound_method %x.ref, %impl.elem1.loc17
// CHECK:STDOUT:   %specific_fn.loc17_46: <specific function> = specific_function %impl.elem1.loc17, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.453]
// CHECK:STDOUT:   %bound_method.loc17_46.2: <bound method> = bound_method %x.ref, %specific_fn.loc17_46
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc17_46.2(%x.ref, %y.ref)
// CHECK:STDOUT:   return %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc17:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.5b1 = expr_pattern %Neither.ref [concrete] in {
// CHECK:STDOUT:       %.loc18_10.2: %Pair.e6e = specific_constant @Pair.%Neither, @Pair(constants.%i32) [concrete = constants.%Pair.val.352]
// CHECK:STDOUT:       %Neither.ref: %Pair.e6e = name_ref Neither, %.loc18_10.2 [concrete = constants.%Pair.val.352]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc18_10.1: %Pair.e6e = splice_block %Neither.ref [concrete = constants.%Pair.val.352] {
// CHECK:STDOUT:     %.loc18_10.2: %Pair.e6e = specific_constant @Pair.%Neither, @Pair(constants.%i32) [concrete = constants.%Pair.val.352]
// CHECK:STDOUT:     %Neither.ref: %Pair.e6e = name_ref Neither, %.loc18_10.2 [concrete = constants.%Pair.val.352]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_1.loc18: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc18_19.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc18_19.1: <bound method> = bound_method %int_1.loc18, %impl.elem0.loc18_19.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc18_19.1: <specific function> = specific_function %impl.elem0.loc18_19.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc18_19.2: <bound method> = bound_method %int_1.loc18, %specific_fn.loc18_19.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18_19: init %u1 = call %bound_method.loc18_19.2(%int_1.loc18) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc18_19.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18_19 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc18_19.2: %u1 = converted %int_1.loc18, %.loc18_19.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc18_19.3: ref %u1 = class_element_access %p.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc18_19.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc18_19.3: <bound method> = bound_method %.loc18_19.2, %impl.elem0.loc18_19.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:   %specific_fn.loc18_19.2: <specific function> = specific_function %impl.elem0.loc18_19.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc18_19.4: <bound method> = bound_method %.loc18_19.2, %specific_fn.loc18_19.2 [concrete = constants.%bound_method.6e8]
// CHECK:STDOUT:   %.loc18_19.4: %u1 = acquire_value %.loc18_19.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc18: init bool = call %bound_method.loc18_19.4(%.loc18_19.2, %.loc18_19.4)
// CHECK:STDOUT:   %.loc18_19.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc18
// CHECK:STDOUT:   %.loc18_19.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc18, %.loc18_19.5
// CHECK:STDOUT:   if %.loc18_19.6 br !match.case.then.loc18 else br !match.case.else.loc18
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc18:
// CHECK:STDOUT:   %int_0.loc18: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc18_32: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc18_32.1: <bound method> = bound_method %int_0.loc18, %impl.elem0.loc18_32 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc18_32: <specific function> = specific_function %impl.elem0.loc18_32, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc18_32.2: <bound method> = bound_method %int_0.loc18, %specific_fn.loc18_32 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18_32: init %i32 = call %bound_method.loc18_32.2(%int_0.loc18) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc18_32: init %i32 = converted %int_0.loc18, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18_32 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc18_32
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc18:
// CHECK:STDOUT:   br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT: !match.done:
// CHECK:STDOUT:   %int_1.loc21: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1.loc21: %.325 = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %bound_method.loc21_10: <bound method> = bound_method %int_1.loc21, %impl.elem1.loc21 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.call: init Core.IntLiteral = call %bound_method.loc21_10(%int_1.loc21) [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %impl.elem0.loc21: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc21_12.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %impl.elem0.loc21 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.0c3]
// CHECK:STDOUT:   %specific_fn.loc21: <specific function> = specific_function %impl.elem0.loc21, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc21_12.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %specific_fn.loc21 [concrete = constants.%bound_method.8ca]
// CHECK:STDOUT:   %.loc21_10.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %.loc21_10.2: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call, %.loc21_10.1 [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21: init %i32 = call %bound_method.loc21_12.2(%.loc21_10.2) [concrete = constants.%int_-1.782]
// CHECK:STDOUT:   %.loc21_12: init %i32 = converted %Core.IntLiteral.as.Negate.impl.Op.call, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21 [concrete = constants.%int_-1.782]
// CHECK:STDOUT:   return %.loc21_12
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Sum64(%p.param: %Pair.e38) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %Pair.e38 = name_ref p, %p
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %x.patt: %pattern_type.c0e = value_binding_pattern x [concrete = constants.%x.patt.059]
// CHECK:STDOUT:     %y.patt: %pattern_type.c0e = value_binding_pattern y [concrete = constants.%y.patt.553]
// CHECK:STDOUT:     %.loc26_30: %pattern_type.652 = tuple_pattern (%x.patt, %y.patt) [concrete = constants.%.f00]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc26: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc26_32.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc26_32.1: <bound method> = bound_method %int_0.loc26, %impl.elem0.loc26_32.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:   %specific_fn.loc26_32.1: <specific function> = specific_function %impl.elem0.loc26_32.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc26_32.2: <bound method> = bound_method %int_0.loc26, %specific_fn.loc26_32.1 [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc26: init %u1 = call %bound_method.loc26_32.2(%int_0.loc26) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc26_32.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc26 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc26_32.2: %u1 = converted %int_0.loc26, %.loc26_32.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc26_32.3: ref %u1 = class_element_access %p.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc26_32.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc26_32.3: <bound method> = bound_method %.loc26_32.2, %impl.elem0.loc26_32.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.fd1]
// CHECK:STDOUT:   %specific_fn.loc26_32.2: <specific function> = specific_function %impl.elem0.loc26_32.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc26_32.4: <bound method> = bound_method %.loc26_32.2, %specific_fn.loc26_32.2 [concrete = constants.%bound_method.c5d]
// CHECK:STDOUT:   %.loc26_32.4: %u1 = acquire_value %.loc26_32.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc26: init bool = call %bound_method.loc26_32.4(%.loc26_32.2, %.loc26_32.4)
// CHECK:STDOUT:   %.loc26_32.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc26
// CHECK:STDOUT:   %.loc26_32.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc26, %.loc26_32.5
// CHECK:STDOUT:   if %.loc26_32.6 br !match.case.then.loc26 else br !match.case.else.loc26
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc26:
// CHECK:STDOUT:   %.loc26_32.7: ref %.d43 = class_element_access %p.ref, element1
// CHECK:STDOUT:   %.loc26_32.8: ref %tuple.type.fc1 = class_element_access %.loc26_32.7, element0
// CHECK:STDOUT:   %tuple.elem0: ref %i64 = tuple_access %.loc26_32.8, element0
// CHECK:STDOUT:   %tuple.elem1: ref %i64 = tuple_access %.loc26_32.8, element1
// CHECK:STDOUT:   %.loc26_32.9: %i64 = acquire_value %tuple.elem0
// CHECK:STDOUT:   %i64.loc26_19: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %x: %i64 = wrapper_binding x, %.loc26_32.9
// CHECK:STDOUT:   %.loc26_32.10: %i64 = acquire_value %tuple.elem1
// CHECK:STDOUT:   %i64.loc26_27: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %y: %i64 = wrapper_binding y, %.loc26_32.10
// CHECK:STDOUT:   %x.ref: %i64 = name_ref x, %x
// CHECK:STDOUT:   %y.ref: %i64 = name_ref y, %y
// CHECK:STDOUT:   %impl.elem1.loc26: %.409 = impl_witness_access constants.%AddWith.impl_witness.835, element1 [concrete = constants.%Int.as.AddWith.impl.Op.615]
// CHECK:STDOUT:   %bound_method.loc26_46.1: <bound method> = bound_method %x.ref, %impl.elem1.loc26
// CHECK:STDOUT:   %specific_fn.loc26_46: <specific function> = specific_function %impl.elem1.loc26, @Int.as.AddWith.impl.Op.1(constants.%int_64) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.521]
// CHECK:STDOUT:   %bound_method.loc26_46.2: <bound method> = bound_method %x.ref, %specific_fn.loc26_46
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i64 = call %bound_method.loc26_46.2(%x.ref, %y.ref)
// CHECK:STDOUT:   return %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc26:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.6b2 = expr_pattern %Neither.ref [concrete] in {
// CHECK:STDOUT:       %.loc27_10.2: %Pair.e38 = specific_constant @Pair.%Neither, @Pair(constants.%i64) [concrete = constants.%Pair.val.34a]
// CHECK:STDOUT:       %Neither.ref: %Pair.e38 = name_ref Neither, %.loc27_10.2 [concrete = constants.%Pair.val.34a]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc27_10.1: %Pair.e38 = splice_block %Neither.ref [concrete = constants.%Pair.val.34a] {
// CHECK:STDOUT:     %.loc27_10.2: %Pair.e38 = specific_constant @Pair.%Neither, @Pair(constants.%i64) [concrete = constants.%Pair.val.34a]
// CHECK:STDOUT:     %Neither.ref: %Pair.e38 = name_ref Neither, %.loc27_10.2 [concrete = constants.%Pair.val.34a]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_1.loc27: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc27_19.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc27_19.1: <bound method> = bound_method %int_1.loc27, %impl.elem0.loc27_19.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc27_19.1: <specific function> = specific_function %impl.elem0.loc27_19.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc27_19.2: <bound method> = bound_method %int_1.loc27, %specific_fn.loc27_19.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc27_19: init %u1 = call %bound_method.loc27_19.2(%int_1.loc27) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc27_19.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc27_19 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc27_19.2: %u1 = converted %int_1.loc27, %.loc27_19.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc27_19.3: ref %u1 = class_element_access %p.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc27_19.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc27_19.3: <bound method> = bound_method %.loc27_19.2, %impl.elem0.loc27_19.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:   %specific_fn.loc27_19.2: <specific function> = specific_function %impl.elem0.loc27_19.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc27_19.4: <bound method> = bound_method %.loc27_19.2, %specific_fn.loc27_19.2 [concrete = constants.%bound_method.6e8]
// CHECK:STDOUT:   %.loc27_19.4: %u1 = acquire_value %.loc27_19.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc27: init bool = call %bound_method.loc27_19.4(%.loc27_19.2, %.loc27_19.4)
// CHECK:STDOUT:   %.loc27_19.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc27
// CHECK:STDOUT:   %.loc27_19.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc27, %.loc27_19.5
// CHECK:STDOUT:   if %.loc27_19.6 br !match.case.then.loc27 else br !match.case.else.loc27
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc27:
// CHECK:STDOUT:   %int_0.loc27: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc27_32: %.b6d = impl_witness_access constants.%ImplicitAs.impl_witness.352, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.44e]
// CHECK:STDOUT:   %bound_method.loc27_32.1: <bound method> = bound_method %int_0.loc27, %impl.elem0.loc27_32 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.491]
// CHECK:STDOUT:   %specific_fn.loc27_32: <specific function> = specific_function %impl.elem0.loc27_32, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87]
// CHECK:STDOUT:   %bound_method.loc27_32.2: <bound method> = bound_method %int_0.loc27, %specific_fn.loc27_32 [concrete = constants.%bound_method.b36]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc27_32: init %i64 = call %bound_method.loc27_32.2(%int_0.loc27) [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   %.loc27_32: init %i64 = converted %int_0.loc27, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc27_32 [concrete = constants.%int_0.b72]
// CHECK:STDOUT:   return %.loc27_32
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc27:
// CHECK:STDOUT:   br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT: !match.done:
// CHECK:STDOUT:   %int_1.loc30: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1.loc30: %.325 = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %bound_method.loc30_10: <bound method> = bound_method %int_1.loc30, %impl.elem1.loc30 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.call: init Core.IntLiteral = call %bound_method.loc30_10(%int_1.loc30) [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %impl.elem0.loc30: %.b6d = impl_witness_access constants.%ImplicitAs.impl_witness.352, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.44e]
// CHECK:STDOUT:   %bound_method.loc30_12.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %impl.elem0.loc30 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.225]
// CHECK:STDOUT:   %specific_fn.loc30: <specific function> = specific_function %impl.elem0.loc30, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87]
// CHECK:STDOUT:   %bound_method.loc30_12.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %specific_fn.loc30 [concrete = constants.%bound_method.671]
// CHECK:STDOUT:   %.loc30_10.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %.loc30_10.2: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call, %.loc30_10.1 [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc30: init %i64 = call %bound_method.loc30_12.2(%.loc30_10.2) [concrete = constants.%int_-1.eb4]
// CHECK:STDOUT:   %.loc30_12: init %i64 = converted %Core.IntLiteral.as.Negate.impl.Op.call, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc30 [concrete = constants.%int_-1.eb4]
// CHECK:STDOUT:   return %.loc30_12
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Pair.ref.loc34_22: %Pair.type = name_ref Pair, file.%Pair.decl [concrete = constants.%Pair.generic]
// CHECK:STDOUT:   %i32.loc34_27: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Pair.loc34_30: type = class_type @Pair, @Pair(constants.%i32) [concrete = constants.%Pair.e6e]
// CHECK:STDOUT:   %.loc34_31: %Pair.Both.type.10a = specific_constant generated.%Pair.Both.decl, @Pair(constants.%i32) [concrete = constants.%Pair.Both.8d2]
// CHECK:STDOUT:   %Both.ref.loc34: %Pair.Both.type.10a = name_ref Both, %.loc34_31 [concrete = constants.%Pair.Both.8d2]
// CHECK:STDOUT:   %int_1.loc34: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %Pair.Both.specific_fn.loc34: <specific function> = specific_function %Both.ref.loc34, @Pair.Both(constants.%i32) [concrete = constants.%Pair.Both.specific_fn.e4f]
// CHECK:STDOUT:   %.loc34_41.1: ref %Pair.e6e = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc34_37: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc34_37.1: <bound method> = bound_method %int_1.loc34, %impl.elem0.loc34_37 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc34_37: <specific function> = specific_function %impl.elem0.loc34_37, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc34_37.2: <bound method> = bound_method %int_1.loc34, %specific_fn.loc34_37 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc34_37: init %i32 = call %bound_method.loc34_37.2(%int_1.loc34) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc34_37.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc34_37 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc34_37.2: %i32 = converted %int_1.loc34, %.loc34_37.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %impl.elem0.loc34_40: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc34_40.1: <bound method> = bound_method %int_2, %impl.elem0.loc34_40 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.93f]
// CHECK:STDOUT:   %specific_fn.loc34_40: <specific function> = specific_function %impl.elem0.loc34_40, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc34_40.2: <bound method> = bound_method %int_2, %specific_fn.loc34_40 [concrete = constants.%bound_method.7df]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc34_40: init %i32 = call %bound_method.loc34_40.2(%int_2) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc34_40.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc34_40 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc34_40.2: %i32 = converted %int_2, %.loc34_40.1 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %Pair.Both.call.loc34: init %Pair.e6e to %.loc34_41.1 = call %Pair.Both.specific_fn.loc34(%.loc34_37.2, %.loc34_40.2)
// CHECK:STDOUT:   %.loc34_41.2: ref %Pair.e6e = temporary %.loc34_41.1, %Pair.Both.call.loc34
// CHECK:STDOUT:   %.loc34_41.3: %Pair.e6e = acquire_value %.loc34_41.2
// CHECK:STDOUT:   %.loc34_18: type = splice_block %Pair.loc34_18 [concrete = constants.%Pair.e6e] {
// CHECK:STDOUT:     %Pair.ref.loc34_10: %Pair.type = name_ref Pair, file.%Pair.decl [concrete = constants.%Pair.generic]
// CHECK:STDOUT:     %i32.loc34_15: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %Pair.loc34_18: type = class_type @Pair, @Pair(constants.%i32) [concrete = constants.%Pair.e6e]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %a: %Pair.e6e = wrapper_binding a, %.loc34_41.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %a.patt: %pattern_type.5b1 = value_binding_pattern a [concrete = constants.%a.patt.756]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Pair.ref.loc35_22: %Pair.type = name_ref Pair, file.%Pair.decl [concrete = constants.%Pair.generic]
// CHECK:STDOUT:   %i64.loc35_27: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %Pair.loc35_30: type = class_type @Pair, @Pair(constants.%i64) [concrete = constants.%Pair.e38]
// CHECK:STDOUT:   %.loc35_31: %Pair.Both.type.409 = specific_constant generated.%Pair.Both.decl, @Pair(constants.%i64) [concrete = constants.%Pair.Both.db2]
// CHECK:STDOUT:   %Both.ref.loc35: %Pair.Both.type.409 = name_ref Both, %.loc35_31 [concrete = constants.%Pair.Both.db2]
// CHECK:STDOUT:   %int_3.loc35: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %int_4: Core.IntLiteral = int_value 4 [concrete = constants.%int_4.0c1]
// CHECK:STDOUT:   %Pair.Both.specific_fn.loc35: <specific function> = specific_function %Both.ref.loc35, @Pair.Both(constants.%i64) [concrete = constants.%Pair.Both.specific_fn.ac5]
// CHECK:STDOUT:   %.loc35_41.1: ref %Pair.e38 = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc35_37: %.b6d = impl_witness_access constants.%ImplicitAs.impl_witness.352, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.44e]
// CHECK:STDOUT:   %bound_method.loc35_37.1: <bound method> = bound_method %int_3.loc35, %impl.elem0.loc35_37 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.a72]
// CHECK:STDOUT:   %specific_fn.loc35_37: <specific function> = specific_function %impl.elem0.loc35_37, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87]
// CHECK:STDOUT:   %bound_method.loc35_37.2: <bound method> = bound_method %int_3.loc35, %specific_fn.loc35_37 [concrete = constants.%bound_method.2a1]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc35_37: init %i64 = call %bound_method.loc35_37.2(%int_3.loc35) [concrete = constants.%int_3.dc6]
// CHECK:STDOUT:   %.loc35_37.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc35_37 [concrete = constants.%int_3.dc6]
// CHECK:STDOUT:   %.loc35_37.2: %i64 = converted %int_3.loc35, %.loc35_37.1 [concrete = constants.%int_3.dc6]
// CHECK:STDOUT:   %impl.elem0.loc35_40: %.b6d = impl_witness_access constants.%ImplicitAs.impl_witness.352, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.44e]
// CHECK:STDOUT:   %bound_method.loc35_40.1: <bound method> = bound_method %int_4, %impl.elem0.loc35_40 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5f4]
// CHECK:STDOUT:   %specific_fn.loc35_40: <specific function> = specific_function %impl.elem0.loc35_40, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87]
// CHECK:STDOUT:   %bound_method.loc35_40.2: <bound method> = bound_method %int_4, %specific_fn.loc35_40 [concrete = constants.%bound_method.bb4]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc35_40: init %i64 = call %bound_method.loc35_40.2(%int_4) [concrete = constants.%int_4.ff1]
// CHECK:STDOUT:   %.loc35_40.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc35_40 [concrete = constants.%int_4.ff1]
// CHECK:STDOUT:   %.loc35_40.2: %i64 = converted %int_4, %.loc35_40.1 [concrete = constants.%int_4.ff1]
// CHECK:STDOUT:   %Pair.Both.call.loc35: init %Pair.e38 to %.loc35_41.1 = call %Pair.Both.specific_fn.loc35(%.loc35_37.2, %.loc35_40.2)
// CHECK:STDOUT:   %.loc35_41.2: ref %Pair.e38 = temporary %.loc35_41.1, %Pair.Both.call.loc35
// CHECK:STDOUT:   %.loc35_41.3: %Pair.e38 = acquire_value %.loc35_41.2
// CHECK:STDOUT:   %.loc35_18: type = splice_block %Pair.loc35_18 [concrete = constants.%Pair.e38] {
// CHECK:STDOUT:     %Pair.ref.loc35_10: %Pair.type = name_ref Pair, file.%Pair.decl [concrete = constants.%Pair.generic]
// CHECK:STDOUT:     %i64.loc35_15: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %Pair.loc35_18: type = class_type @Pair, @Pair(constants.%i64) [concrete = constants.%Pair.e38]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %b: %Pair.e38 = wrapper_binding b, %.loc35_41.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %b.patt: %pattern_type.6b2 = value_binding_pattern b [concrete = constants.%b.patt.d16]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Sum64.ref: %Sum64.type = name_ref Sum64, file.%Sum64.decl [concrete = constants.%Sum64]
// CHECK:STDOUT:   %b.ref: %Pair.e38 = name_ref b, %b
// CHECK:STDOUT:   %Sum64.call: init %i64 = call %Sum64.ref(%b.ref)
// CHECK:STDOUT:   %int_7: Core.IntLiteral = int_value 7 [concrete = constants.%int_7.29f]
// CHECK:STDOUT:   %impl.elem1.loc36: %.f67 = impl_witness_access constants.%EqWith.impl_witness.8d4, element1 [concrete = constants.%Int.as.EqWith.impl.NotEqual.d9f7af.2]
// CHECK:STDOUT:   %bound_method.loc36_16.1: <bound method> = bound_method %Sum64.call, %impl.elem1.loc36
// CHECK:STDOUT:   %specific_fn.loc36_16: <specific function> = specific_function %impl.elem1.loc36, @Int.as.EqWith.impl.NotEqual.3(constants.%int_64, constants.%ImplicitAs.facet.864) [concrete = constants.%Int.as.EqWith.impl.NotEqual.specific_fn.6df0ce.1]
// CHECK:STDOUT:   %bound_method.loc36_16.2: <bound method> = bound_method %Sum64.call, %specific_fn.loc36_16
// CHECK:STDOUT:   %.loc36_14.1: %i64 = value_of_initializer %Sum64.call
// CHECK:STDOUT:   %.loc36_14.2: %i64 = converted %Sum64.call, %.loc36_14.1
// CHECK:STDOUT:   %.loc36_16: %Int.as.EqWith.impl.NotEqual.type.ca8b6e.1 = specific_constant imports.%Core.NotEqual.7e1, @Int.as.EqWith.impl.959(constants.%int_64, constants.%ImplicitAs.facet.864) [concrete = constants.%Int.as.EqWith.impl.NotEqual.d9f7af.1]
// CHECK:STDOUT:   %NotEqual.ref: %Int.as.EqWith.impl.NotEqual.type.ca8b6e.1 = name_ref NotEqual, %.loc36_16 [concrete = constants.%Int.as.EqWith.impl.NotEqual.d9f7af.1]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.bound: <bound method> = bound_method %.loc36_14.2, %NotEqual.ref
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.specific_fn: <specific function> = specific_function %NotEqual.ref, @Int.as.EqWith.impl.NotEqual.4(constants.%int_64, constants.%ImplicitAs.facet.864) [concrete = constants.%Int.as.EqWith.impl.NotEqual.specific_fn.6df0ce.2]
// CHECK:STDOUT:   %bound_method.loc36_16.3: <bound method> = bound_method %.loc36_14.2, %Int.as.EqWith.impl.NotEqual.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc36: %.b6d = impl_witness_access constants.%ImplicitAs.impl_witness.352, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.44e]
// CHECK:STDOUT:   %bound_method.loc36_19.1: <bound method> = bound_method %int_7, %impl.elem0.loc36 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.45d]
// CHECK:STDOUT:   %specific_fn.loc36_19: <specific function> = specific_function %impl.elem0.loc36, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87]
// CHECK:STDOUT:   %bound_method.loc36_19.2: <bound method> = bound_method %int_7, %specific_fn.loc36_19 [concrete = constants.%bound_method.b26]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc36: init %i64 = call %bound_method.loc36_19.2(%int_7) [concrete = constants.%int_7.240]
// CHECK:STDOUT:   %.loc36_19.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc36 [concrete = constants.%int_7.240]
// CHECK:STDOUT:   %.loc36_19.2: %i64 = converted %int_7, %.loc36_19.1 [concrete = constants.%int_7.240]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.call: init bool = call %bound_method.loc36_16.3(%.loc36_14.2, %.loc36_19.2)
// CHECK:STDOUT:   %.loc36_20.1: bool = value_of_initializer %Int.as.EqWith.impl.NotEqual.call
// CHECK:STDOUT:   %.loc36_20.2: bool = converted %Int.as.EqWith.impl.NotEqual.call, %.loc36_20.1
// CHECK:STDOUT:   if %.loc36_20.2 br !if.then else br !if.else
// CHECK:STDOUT:
// CHECK:STDOUT: !if.then:
// CHECK:STDOUT:   %int_1.loc37: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc37: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc37_13.1: <bound method> = bound_method %int_1.loc37, %impl.elem0.loc37 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc37: <specific function> = specific_function %impl.elem0.loc37, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc37_13.2: <bound method> = bound_method %int_1.loc37, %specific_fn.loc37 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc37: init %i32 = call %bound_method.loc37_13.2(%int_1.loc37) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc37: init %i32 = converted %int_1.loc37, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc37 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   return %.loc37
// CHECK:STDOUT:
// CHECK:STDOUT: !if.else:
// CHECK:STDOUT:   %Sum32.ref: %Sum32.type = name_ref Sum32, file.%Sum32.decl [concrete = constants.%Sum32]
// CHECK:STDOUT:   %a.ref: %Pair.e6e = name_ref a, %a
// CHECK:STDOUT:   %Sum32.call: init %i32 = call %Sum32.ref(%a.ref)
// CHECK:STDOUT:   %int_3.loc39: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %impl.elem1.loc39: %.2e1 = impl_witness_access constants.%SubWith.impl_witness.ddd, element1 [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.2]
// CHECK:STDOUT:   %bound_method.loc39_19.1: <bound method> = bound_method %Sum32.call, %impl.elem1.loc39
// CHECK:STDOUT:   %specific_fn.loc39_19: <specific function> = specific_function %impl.elem1.loc39, @Int.as.SubWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.specific_fn.ea7552.1]
// CHECK:STDOUT:   %bound_method.loc39_19.2: <bound method> = bound_method %Sum32.call, %specific_fn.loc39_19
// CHECK:STDOUT:   %.loc39_17.1: %i32 = value_of_initializer %Sum32.call
// CHECK:STDOUT:   %.loc39_17.2: %i32 = converted %Sum32.call, %.loc39_17.1
// CHECK:STDOUT:   %.loc39_19: %Int.as.SubWith.impl.Op.type.1d0fca.1 = specific_constant imports.%Core.Op.21a, @Int.as.SubWith.impl.393(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.SubWith.impl.Op.type.1d0fca.1 = name_ref Op, %.loc39_19 [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.1]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.bound: <bound method> = bound_method %.loc39_17.2, %Op.ref
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.SubWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.specific_fn.ea7552.2]
// CHECK:STDOUT:   %bound_method.loc39_19.3: <bound method> = bound_method %.loc39_17.2, %Int.as.SubWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc39: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc39_21.1: <bound method> = bound_method %int_3.loc39, %impl.elem0.loc39 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.345]
// CHECK:STDOUT:   %specific_fn.loc39_21: <specific function> = specific_function %impl.elem0.loc39, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc39_21.2: <bound method> = bound_method %int_3.loc39, %specific_fn.loc39_21 [concrete = constants.%bound_method.09c]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc39: init %i32 = call %bound_method.loc39_21.2(%int_3.loc39) [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc39_21.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc39 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc39_21.2: %i32 = converted %int_3.loc39, %.loc39_21.1 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.call: init %i32 = call %bound_method.loc39_19.3(%.loc39_17.2, %.loc39_21.2)
// CHECK:STDOUT:   return %Int.as.SubWith.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc35_41.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc35_41.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc35_41.3(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc35_41.4(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc35_41.5(%self.param: ref %tuple.type.fc1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc35_41.6(%self.param: ref %.d43) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc35_41.7(%self.param: ref %struct_type.discriminant.payload.b29) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc35_41.8(%self.param: ref %Pair.e38) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc34_41.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc34_41.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc34_41.3(%self.param: ref %tuple.type.35f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc34_41.4(%self.param: ref %.434) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc34_41.5(%self.param: ref %struct_type.discriminant.payload.6f3) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc34_41.6(%self.param: ref %Pair.e6e) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Pair(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc10_14.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc10_14.1 => constants.%T.d9f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Pair.Both(constants.%T.d9f) {
// CHECK:STDOUT:   %T => constants.%T.d9f
// CHECK:STDOUT:   %pattern_type.loc10_22.1 => constants.%pattern_type.e6836e.1
// CHECK:STDOUT:   %_.param_patt.loc10_22.3 => constants.%_.param_patt.79b
// CHECK:STDOUT:   %_.patt.loc10_22.3 => constants.%_.patt.2a8
// CHECK:STDOUT:   %Pair.loc10_22.1 => constants.%Pair.248
// CHECK:STDOUT:   %.loc10_22.9 => constants.%.267
// CHECK:STDOUT:   %pattern_type.loc10_22.2 => constants.%pattern_type.115
// CHECK:STDOUT:   %return.param_patt.loc10_22.2 => constants.%return.param_patt.8bc
// CHECK:STDOUT:   %return.patt.loc10_22.2 => constants.%return.patt.c07
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Pair(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc10_14.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc10_14.1 => constants.%i32
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %x.param_patt => constants.%x.param_patt.051
// CHECK:STDOUT:   %x.patt => constants.%x.patt.0f7
// CHECK:STDOUT:   %y.param_patt => constants.%y.param_patt.665
// CHECK:STDOUT:   %y.patt => constants.%y.patt.e18
// CHECK:STDOUT:   %require_complete.loc11 => constants.%complete_type.f8a
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.35f
// CHECK:STDOUT:   %.loc13_1.14 => constants.%.434
// CHECK:STDOUT:   %struct_type.discriminant.payload => constants.%struct_type.discriminant.payload.6f3
// CHECK:STDOUT:   %complete_type.loc13_1.2 => constants.%complete_type.15f
// CHECK:STDOUT:   %Pair.Both.type => constants.%Pair.Both.type.10a
// CHECK:STDOUT:   %Pair.Both => constants.%Pair.Both.8d2
// CHECK:STDOUT:   %Pair => constants.%Pair.e6e
// CHECK:STDOUT:   %require_complete.loc13 => constants.%complete_type.15f
// CHECK:STDOUT:   %uninit.loc13_1.2 => constants.%uninit.e1a
// CHECK:STDOUT:   %Pair.val => constants.%Pair.val.352
// CHECK:STDOUT:   %.loc13_1.15 => constants.%.252
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Pair(constants.%i64) {
// CHECK:STDOUT:   %T.patt.loc10_14.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc10_14.1 => constants.%i64
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.c0e
// CHECK:STDOUT:   %x.param_patt => constants.%x.param_patt.af9
// CHECK:STDOUT:   %x.patt => constants.%x.patt.3ca
// CHECK:STDOUT:   %y.param_patt => constants.%y.param_patt.000
// CHECK:STDOUT:   %y.patt => constants.%y.patt.c1e
// CHECK:STDOUT:   %require_complete.loc11 => constants.%complete_type.4a1
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.fc1
// CHECK:STDOUT:   %.loc13_1.14 => constants.%.d43
// CHECK:STDOUT:   %struct_type.discriminant.payload => constants.%struct_type.discriminant.payload.b29
// CHECK:STDOUT:   %complete_type.loc13_1.2 => constants.%complete_type.f21
// CHECK:STDOUT:   %Pair.Both.type => constants.%Pair.Both.type.409
// CHECK:STDOUT:   %Pair.Both => constants.%Pair.Both.db2
// CHECK:STDOUT:   %Pair => constants.%Pair.e38
// CHECK:STDOUT:   %require_complete.loc13 => constants.%complete_type.f21
// CHECK:STDOUT:   %uninit.loc13_1.2 => constants.%uninit.1e4
// CHECK:STDOUT:   %Pair.val => constants.%Pair.val.34a
// CHECK:STDOUT:   %.loc13_1.15 => constants.%.bdf
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Pair.Both(constants.%i32) {
// CHECK:STDOUT:   %T => constants.%i32
// CHECK:STDOUT:   %pattern_type.loc10_22.1 => constants.%pattern_type.d94
// CHECK:STDOUT:   %_.param_patt.loc10_22.3 => constants.%_.param_patt.477
// CHECK:STDOUT:   %_.patt.loc10_22.3 => constants.%_.patt.493
// CHECK:STDOUT:   %Pair.loc10_22.1 => constants.%Pair.e6e
// CHECK:STDOUT:   %.loc10_22.9 => constants.%.8e1
// CHECK:STDOUT:   %pattern_type.loc10_22.2 => constants.%pattern_type.5b1
// CHECK:STDOUT:   %return.param_patt.loc10_22.2 => constants.%return.param_patt.3b7
// CHECK:STDOUT:   %return.patt.loc10_22.2 => constants.%return.patt.0d7
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc10_22.1 => constants.%complete_type.f8a
// CHECK:STDOUT:   %require_complete.loc10_22.2 => constants.%complete_type.15f
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.35f
// CHECK:STDOUT:   %.loc10_22.10 => constants.%.434
// CHECK:STDOUT:   %uninit.loc10_22.2 => constants.%uninit.e1a
// CHECK:STDOUT:   %Pair.val => constants.%Pair.val.895
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Pair.Both(constants.%i64) {
// CHECK:STDOUT:   %T => constants.%i64
// CHECK:STDOUT:   %pattern_type.loc10_22.1 => constants.%pattern_type.c0e
// CHECK:STDOUT:   %_.param_patt.loc10_22.3 => constants.%_.param_patt.e18
// CHECK:STDOUT:   %_.patt.loc10_22.3 => constants.%_.patt.3a8
// CHECK:STDOUT:   %Pair.loc10_22.1 => constants.%Pair.e38
// CHECK:STDOUT:   %.loc10_22.9 => constants.%.90f
// CHECK:STDOUT:   %pattern_type.loc10_22.2 => constants.%pattern_type.6b2
// CHECK:STDOUT:   %return.param_patt.loc10_22.2 => constants.%return.param_patt.092
// CHECK:STDOUT:   %return.patt.loc10_22.2 => constants.%return.patt.e8d
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc10_22.1 => constants.%complete_type.4a1
// CHECK:STDOUT:   %require_complete.loc10_22.2 => constants.%complete_type.f21
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.fc1
// CHECK:STDOUT:   %.loc10_22.10 => constants.%.d43
// CHECK:STDOUT:   %uninit.loc10_22.2 => constants.%uninit.1e4
// CHECK:STDOUT:   %Pair.val => constants.%Pair.val.0f3
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- guard.carbon = $guard
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen.e58: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Opt.type: type = parameterized_class_name_type @Opt [concrete]
// CHECK:STDOUT:   %Opt.generic: %Opt.type = struct_value () [concrete]
// CHECK:STDOUT:   %Opt.bb7: type = class_type @Opt, @Opt(%T.d9f) [symbolic]
// CHECK:STDOUT:   %pattern_type.e6836e.1: type = pattern_type %T.d9f [symbolic]
// CHECK:STDOUT:   %value.param_patt.6cd: %pattern_type.e6836e.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %value.patt.79a: %pattern_type.e6836e.1 = wrapper_binding_pattern value, %value.param_patt.6cd [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %require_complete.4b70cb.1: <witness> = require_complete_type %T.d9f [symbolic]
// CHECK:STDOUT:   %tuple.type.54b: type = tuple_type (%T.d9f) [symbolic]
// CHECK:STDOUT:   %.43d: type = custom_layout_type {size=0, align=0, .Some@0: %tuple.type.54b} [symbolic]
// CHECK:STDOUT:   %struct_type.discriminant.payload.099: type = struct_type {.discriminant: %u1, .payload: %.43d} [symbolic]
// CHECK:STDOUT:   %complete_type.d0d: <witness> = complete_type_witness %struct_type.discriminant.payload.099 [symbolic]
// CHECK:STDOUT:   %struct_type.discriminant: type = struct_type {.discriminant: %u1} [concrete]
// CHECK:STDOUT:   %_.param_patt.79b: %pattern_type.e6836e.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %_.patt.2a8: %pattern_type.e6836e.1 = wrapper_binding_pattern _, %_.param_patt.79b [symbolic]
// CHECK:STDOUT:   %.309: Core.Form = init_form %Opt.bb7 [symbolic]
// CHECK:STDOUT:   %pattern_type.491: type = pattern_type %Opt.bb7 [symbolic]
// CHECK:STDOUT:   %return.param_patt.baa: %pattern_type.491 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.e19: %pattern_type.491 = return_slot_pattern %return.param_patt.baa, %Opt.bb7 [symbolic]
// CHECK:STDOUT:   %Opt.Some.type.949: type = fn_type @Opt.Some, @Opt(%T.d9f) [symbolic]
// CHECK:STDOUT:   %Opt.Some.727: %Opt.Some.type.949 = struct_value () [symbolic]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %require_complete.d15: <witness> = require_complete_type %Opt.bb7 [symbolic]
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
// CHECK:STDOUT:   %uninit.548: %.43d = uninitialized_value [symbolic]
// CHECK:STDOUT:   %Opt.val.cc8: %Opt.bb7 = struct_value (%int_0.97a, %uninit.548) [symbolic]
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
// CHECK:STDOUT:   %Opt.val.c6a: %Opt.bb7 = struct_value (%int_1.5c2, %uninit.548) [symbolic]
// CHECK:STDOUT:   %.c88: ref %Opt.bb7 = temporary invalid, %Opt.val.c6a [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Opt.90b: type = class_type @Opt, @Opt(%i32) [concrete]
// CHECK:STDOUT:   %pattern_type.52f: type = pattern_type %Opt.90b [concrete]
// CHECK:STDOUT:   %o.param_patt: %pattern_type.52f = value_param_pattern [concrete]
// CHECK:STDOUT:   %o.patt: %pattern_type.52f = wrapper_binding_pattern o, %o.param_patt [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Sign.type: type = fn_type @Sign [concrete]
// CHECK:STDOUT:   %Sign: %Sign.type = struct_value () [concrete]
// CHECK:STDOUT:   %value.param_patt.2ad: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %value.patt.f70: %pattern_type.d94 = wrapper_binding_pattern value, %value.param_patt.2ad [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.ece0: type = custom_layout_type {size=4, align=4, .Some@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.023: type = struct_type {.discriminant: %u1, .payload: %.ece0} [concrete]
// CHECK:STDOUT:   %complete_type.fa8: <witness> = complete_type_witness %struct_type.discriminant.payload.023 [concrete]
// CHECK:STDOUT:   %Opt.Some.type.dcb: type = fn_type @Opt.Some, @Opt(%i32) [concrete]
// CHECK:STDOUT:   %Opt.Some.639: %Opt.Some.type.dcb = struct_value () [concrete]
// CHECK:STDOUT:   %uninit.96b: %.ece0 = uninitialized_value [concrete]
// CHECK:STDOUT:   %Opt.val.306: %Opt.90b = struct_value (%int_1.5c2, %uninit.96b) [concrete]
// CHECK:STDOUT:   %.faa: ref %Opt.90b = temporary invalid, %Opt.val.306 [concrete]
// CHECK:STDOUT:   %v.patt: %pattern_type.d94 = value_binding_pattern v [concrete]
// CHECK:STDOUT:   %pattern_type.6e0: type = pattern_type %tuple.type.294 [concrete]
// CHECK:STDOUT:   %.d4d: %pattern_type.6e0 = tuple_pattern (%v.patt) [concrete]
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
// CHECK:STDOUT:   %OrderedWith.type.d71: type = facet_type <@OrderedWith, @OrderedWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %T.51d: %ImplicitAs.type.7163d0.1 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.7167b7.1: type = fn_type @Int.as.OrderedWith.impl.Greater.2, @Int.as.OrderedWith.impl.e36(%N, %T.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.c5d858.1: %Int.as.OrderedWith.impl.Greater.type.7167b7.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.7167b7.2: type = fn_type @Int.as.OrderedWith.impl.Greater.3, @Int.as.OrderedWith.impl.e36(%N, %T.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.c5d858.2: %Int.as.OrderedWith.impl.Greater.type.7167b7.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d40: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %OrderedWith.impl_witness.42d: <witness> = impl_witness imports.%OrderedWith.impl_witness_table.435, @Int.as.OrderedWith.impl.e36(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %OrderedWith.facet.802: %OrderedWith.type.d71 = facet_value %i32, (%OrderedWith.impl_witness.42d) [concrete]
// CHECK:STDOUT:   %OrderedWith.WithSelf.Greater.type.63f: type = fn_type @OrderedWith.WithSelf.Greater, @OrderedWith.WithSelf(Core.IntLiteral, %OrderedWith.facet.802) [concrete]
// CHECK:STDOUT:   %.67e: type = fn_type_with_self_type %OrderedWith.WithSelf.Greater.type.63f, %OrderedWith.facet.802 [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.812bb6.1: type = fn_type @Int.as.OrderedWith.impl.Greater.3, @Int.as.OrderedWith.impl.e36(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.6a3833.1: %Int.as.OrderedWith.impl.Greater.type.812bb6.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.type.812bb6.2: type = fn_type @Int.as.OrderedWith.impl.Greater.2, @Int.as.OrderedWith.impl.e36(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.6a3833.2: %Int.as.OrderedWith.impl.Greater.type.812bb6.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.specific_fn.2462f0.1: <specific function> = specific_function %Int.as.OrderedWith.impl.Greater.6a3833.2, @Int.as.OrderedWith.impl.Greater.2(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.specific_fn.2462f0.2: <specific function> = specific_function %Int.as.OrderedWith.impl.Greater.6a3833.1, @Int.as.OrderedWith.impl.Greater.3(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet.d40 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.98b: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %w.patt: %pattern_type.d94 = value_binding_pattern w [concrete]
// CHECK:STDOUT:   %.1f6: %pattern_type.6e0 = tuple_pattern (%w.patt) [concrete]
// CHECK:STDOUT:   %SubWith.type.4af: type = facet_type <@SubWith, @SubWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %U.51d: %ImplicitAs.type.7163d0.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.71af51.1: type = fn_type @Int.as.SubWith.impl.Op.2, @Int.as.SubWith.impl.393(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.e9451c.1: %Int.as.SubWith.impl.Op.type.71af51.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.71af51.2: type = fn_type @Int.as.SubWith.impl.Op.3, @Int.as.SubWith.impl.393(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.e9451c.2: %Int.as.SubWith.impl.Op.type.71af51.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubWith.impl_witness.ddd: <witness> = impl_witness imports.%SubWith.impl_witness_table.cfe, @Int.as.SubWith.impl.393(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %SubWith.facet.962: %SubWith.type.4af = facet_value %i32, (%SubWith.impl_witness.ddd) [concrete]
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type.a2a: type = fn_type @SubWith.WithSelf.Op, @SubWith.WithSelf(Core.IntLiteral, %SubWith.facet.962) [concrete]
// CHECK:STDOUT:   %.2e1: type = fn_type_with_self_type %SubWith.WithSelf.Op.type.a2a, %SubWith.facet.962 [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.1d0fca.1: type = fn_type @Int.as.SubWith.impl.Op.3, @Int.as.SubWith.impl.393(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.f0c2ea.1: %Int.as.SubWith.impl.Op.type.1d0fca.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.1d0fca.2: type = fn_type @Int.as.SubWith.impl.Op.2, @Int.as.SubWith.impl.393(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.f0c2ea.2: %Int.as.SubWith.impl.Op.type.1d0fca.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn.ea7552.1: <specific function> = specific_function %Int.as.SubWith.impl.Op.f0c2ea.2, @Int.as.SubWith.impl.Op.2(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn.ea7552.2: <specific function> = specific_function %Int.as.SubWith.impl.Op.f0c2ea.1, @Int.as.SubWith.impl.Op.3(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.aad: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %bound_method.6e8: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
// CHECK:STDOUT:   %int_10: Core.IntLiteral = int_value 10 [concrete]
// CHECK:STDOUT:   %Negate.type: type = facet_type <@Negate> [concrete]
// CHECK:STDOUT:   %Negate.impl_witness: <witness> = impl_witness imports.%Negate.impl_witness_table [concrete]
// CHECK:STDOUT:   %Negate.facet: %Negate.type = facet_value Core.IntLiteral, (%Negate.impl_witness) [concrete]
// CHECK:STDOUT:   %Negate.WithSelf.Op.type.43b: type = fn_type @Negate.WithSelf.Op, @Negate.WithSelf(%Negate.facet) [concrete]
// CHECK:STDOUT:   %.325: type = fn_type_with_self_type %Negate.WithSelf.Op.type.43b, %Negate.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.type: type = fn_type @Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op: %Core.IntLiteral.as.Negate.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.bound.a54: <bound method> = bound_method %int_10, %Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %int_-10.06d: Core.IntLiteral = int_value -10 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.7dd: <bound method> = bound_method %int_-10.06d, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.11b: <bound method> = bound_method %int_-10.06d, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_-10.bee: %i32 = int_value -10 [concrete]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.bound.97e: <bound method> = bound_method %int_2, %Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %int_-2.962: Core.IntLiteral = int_value -2 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.7b5: <bound method> = bound_method %int_-2.962, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.8f8: <bound method> = bound_method %int_-2.962, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_-2.4dd: %i32 = int_value -2 [concrete]
// CHECK:STDOUT:   %Run.type: type = fn_type @Run [concrete]
// CHECK:STDOUT:   %Run: %Run.type = struct_value () [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.52f = value_binding_pattern s [concrete]
// CHECK:STDOUT:   %int_7.29f: Core.IntLiteral = int_value 7 [concrete]
// CHECK:STDOUT:   %_.param_patt.477: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %_.patt.493: %pattern_type.d94 = wrapper_binding_pattern _, %_.param_patt.477 [concrete]
// CHECK:STDOUT:   %.26f: Core.Form = init_form %Opt.90b [concrete]
// CHECK:STDOUT:   %return.param_patt.b9f: %pattern_type.52f = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.d30: %pattern_type.52f = return_slot_pattern %return.param_patt.b9f, %Opt.90b [concrete]
// CHECK:STDOUT:   %Opt.Some.specific_fn: <specific function> = specific_function %Opt.Some.639, @Opt.Some(%i32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.981: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.4f6: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_7.a13: %i32 = int_value 7 [concrete]
// CHECK:STDOUT:   %Opt.val.a68: %Opt.90b = struct_value (%int_0.97a, %uninit.96b) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.6b0 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.bc4c = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.43b: @Int.as.OrderedWith.impl.e36.%Int.as.OrderedWith.impl.Greater.type.2 (%Int.as.OrderedWith.impl.Greater.type.7167b7.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.OrderedWith.impl.e36.%Int.as.OrderedWith.impl.Greater.2 (constants.%Int.as.OrderedWith.impl.Greater.c5d858.1)]
// CHECK:STDOUT:   %Core.import_ref.61a = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OrderedWith.impl_witness_table.435 = impl_witness_table (%Core.import_ref.6b0, %Core.import_ref.bc4c, %Core.import_ref.43b, %Core.import_ref.61a), @Int.as.OrderedWith.impl.e36 [concrete]
// CHECK:STDOUT:   %Core.Greater.598: @Int.as.OrderedWith.impl.e36.%Int.as.OrderedWith.impl.Greater.type.1 (%Int.as.OrderedWith.impl.Greater.type.7167b7.2) = import_ref Core//prelude/types/int, Greater, loaded [symbolic = @Int.as.OrderedWith.impl.e36.%Int.as.OrderedWith.impl.Greater.1 (constants.%Int.as.OrderedWith.impl.Greater.c5d858.2)]
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.ffdb: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffdb), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.770450.2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.62c: @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.type.2 (%Int.as.SubWith.impl.Op.type.71af51.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.2 (constants.%Int.as.SubWith.impl.Op.e9451c.1)]
// CHECK:STDOUT:   %SubWith.impl_witness_table.cfe = impl_witness_table (%Core.import_ref.770450.2, %Core.import_ref.62c), @Int.as.SubWith.impl.393 [concrete]
// CHECK:STDOUT:   %Core.Op.21a: @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.type.1 (%Int.as.SubWith.impl.Op.type.71af51.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.1 (constants.%Int.as.SubWith.impl.Op.e9451c.2)]
// CHECK:STDOUT:   %Core.import_ref.abd = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9009: %Core.IntLiteral.as.Negate.impl.Op.type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %Negate.impl_witness_table = impl_witness_table (%Core.import_ref.abd, %Core.import_ref.9009), @Core.IntLiteral.as.Negate.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %Opt.Some.decl: @Opt.%Opt.Some.type (%Opt.Some.type.949) = fn_decl @Opt.Some [symbolic = @Opt.%Opt.Some (constants.%Opt.Some.727)] {
// CHECK:STDOUT:     %_.param_patt.loc11_21.1: @Opt.Some.%pattern_type.loc11_21.1 (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %_.param_patt.loc11_21.2 (constants.%_.param_patt.79b)]
// CHECK:STDOUT:     %_.patt.loc11_21.1: @Opt.Some.%pattern_type.loc11_21.1 (%pattern_type.e6836e.1) = wrapper_binding_pattern _, %_.param_patt.loc11_21.1 [symbolic = %_.patt.loc11_21.2 (constants.%_.patt.2a8)]
// CHECK:STDOUT:     %return.param_patt.loc11_21.1: @Opt.Some.%pattern_type.loc11_21.2 (%pattern_type.491) = out_param_pattern [symbolic = %return.param_patt.loc11_21.2 (constants.%return.param_patt.baa)]
// CHECK:STDOUT:     %return.patt.loc11_21.1: @Opt.Some.%pattern_type.loc11_21.2 (%pattern_type.491) = return_slot_pattern %return.param_patt.loc11_21.1, %Opt.loc11_21.2 [symbolic = %return.patt.loc11_21.2 (constants.%return.patt.e19)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Opt.loc11_21.2: type = class_type @Opt, @Opt(constants.%T.d9f) [symbolic = %Opt.loc11_21.1 (constants.%Opt.bb7)]
// CHECK:STDOUT:     %.loc11_21.11: Core.Form = init_form %Opt.loc11_21.2 [symbolic = %.loc11_21.9 (constants.%.309)]
// CHECK:STDOUT:     %_.param: @Opt.Some.%T (%T.d9f) = value_param call_param0
// CHECK:STDOUT:     %_: @Opt.Some.%T (%T.d9f) = wrapper_binding _, %_.param
// CHECK:STDOUT:     %return.param: ref @Opt.Some.%Opt.loc11_21.1 (%Opt.bb7) = out_param call_param1
// CHECK:STDOUT:     %return: ref @Opt.Some.%Opt.loc11_21.1 (%Opt.bb7) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Opt.decl: %Opt.type = class_decl @Opt [concrete = constants.%Opt.generic] {
// CHECK:STDOUT:     %T.patt.loc11_13.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc11_13.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc11_15.1: type = splice_block %.loc11_15.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %.loc11_15.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc11_13.2: type = symbolic_binding T, 0 [symbolic = %T.loc11_13.1 (constants.%T.d9f)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Sign.decl: %Sign.type = fn_decl @Sign [concrete = constants.%Sign] {
// CHECK:STDOUT:     %o.param_patt: %pattern_type.52f = value_param_pattern [concrete = constants.%o.param_patt]
// CHECK:STDOUT:     %o.patt: %pattern_type.52f = wrapper_binding_pattern o, %o.param_patt [concrete = constants.%o.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc16_25 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc16_25: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc16_25: Core.Form = init_form %i32.loc16_25 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %o.param: %Opt.90b = value_param call_param0
// CHECK:STDOUT:     %.loc16_19: type = splice_block %Opt [concrete = constants.%Opt.90b] {
// CHECK:STDOUT:       %Opt.ref: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:       %i32.loc16_16: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %Opt: type = class_type @Opt, @Opt(constants.%i32) [concrete = constants.%Opt.90b]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %o: %Opt.90b = wrapper_binding o, %o.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Run.decl: %Run.type = fn_decl @Run [concrete = constants.%Run] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc26 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc26: Core.Form = init_form %i32.loc26 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @Opt(%T.loc11_13.2: type) {
// CHECK:STDOUT:   %T.patt.loc11_13.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc11_13.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc11_13.1: type = symbolic_binding T, 0 [symbolic = %T.loc11_13.1 (constants.%T.d9f)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc11_13.1 [symbolic = %pattern_type (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %value.param_patt: @Opt.%pattern_type (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %value.param_patt (constants.%value.param_patt.6cd)]
// CHECK:STDOUT:   %value.patt: @Opt.%pattern_type (%pattern_type.e6836e.1) = wrapper_binding_pattern value, %value.param_patt [symbolic = %value.patt (constants.%value.patt.79a)]
// CHECK:STDOUT:   %require_complete.loc12: <witness> = require_complete_type %T.loc11_13.1 [symbolic = %require_complete.loc12 (constants.%require_complete.4b70cb.1)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T.loc11_13.1) [symbolic = %tuple.type (constants.%tuple.type.54b)]
// CHECK:STDOUT:   %.loc14_1.14: type = custom_layout_type {size=0, align=0, .Some@0: @Opt.%tuple.type (%tuple.type.54b)} [symbolic = %.loc14_1.14 (constants.%.43d)]
// CHECK:STDOUT:   %struct_type.discriminant.payload: type = struct_type {.discriminant: %u1, .payload: @Opt.%.loc14_1.14 (%.43d)} [symbolic = %struct_type.discriminant.payload (constants.%struct_type.discriminant.payload.099)]
// CHECK:STDOUT:   %complete_type.loc14_1.2: <witness> = complete_type_witness %struct_type.discriminant.payload [symbolic = %complete_type.loc14_1.2 (constants.%complete_type.d0d)]
// CHECK:STDOUT:   %Opt.Some.type: type = fn_type @Opt.Some, @Opt(%T.loc11_13.1) [symbolic = %Opt.Some.type (constants.%Opt.Some.type.949)]
// CHECK:STDOUT:   %Opt.Some: @Opt.%Opt.Some.type (%Opt.Some.type.949) = struct_value () [symbolic = %Opt.Some (constants.%Opt.Some.727)]
// CHECK:STDOUT:   %Opt: type = class_type @Opt, @Opt(%T.loc11_13.1) [symbolic = %Opt (constants.%Opt.bb7)]
// CHECK:STDOUT:   %require_complete.loc14: <witness> = require_complete_type %Opt [symbolic = %require_complete.loc14 (constants.%require_complete.d15)]
// CHECK:STDOUT:   %uninit.loc14_1.2: @Opt.%.loc14_1.14 (%.43d) = uninitialized_value [symbolic = %uninit.loc14_1.2 (constants.%uninit.548)]
// CHECK:STDOUT:   %Opt.val: @Opt.%Opt (%Opt.bb7) = struct_value (constants.%int_1.5c2, %uninit.loc14_1.2) [symbolic = %Opt.val (constants.%Opt.val.c6a)]
// CHECK:STDOUT:   %.loc14_1.15: ref @Opt.%Opt (%Opt.bb7) = temporary invalid, %Opt.val [symbolic = %.loc14_1.15 (constants.%.c88)]
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     %value.param: @Opt.%T.loc11_13.1 (%T.d9f) = value_param call_param0
// CHECK:STDOUT:     %T.ref: type = name_ref T, %T.loc11_13.2 [symbolic = %T.loc11_13.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %value: @Opt.%T.loc11_13.1 (%T.d9f) = wrapper_binding value, %value.param
// CHECK:STDOUT:     %.loc14_1.1: type = custom_layout_type {size=0, align=0, .Some@0: %tuple.type.54b} [symbolic = %.loc14_1.14 (constants.%.43d)]
// CHECK:STDOUT:     %complete_type.loc14_1.1: <witness> = complete_type_witness constants.%struct_type.discriminant.payload.099 [symbolic = %complete_type.loc14_1.2 (constants.%complete_type.d0d)]
// CHECK:STDOUT:     %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem0.loc14_1.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:     %bound_method.loc14_1.1: <bound method> = bound_method %int_1, %impl.elem0.loc14_1.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:     %specific_fn.loc14_1.1: <specific function> = specific_function %impl.elem0.loc14_1.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:     %bound_method.loc14_1.2: <bound method> = bound_method %int_1, %specific_fn.loc14_1.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc14_1.2(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc14_1.2: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc14_1.3: %u1 = converted %int_1, %.loc14_1.2 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc14_1.4: %struct_type.discriminant = struct_literal (%.loc14_1.3) [concrete = constants.%struct]
// CHECK:STDOUT:     %impl.elem0.loc14_1.2: %.b74 = impl_witness_access constants.%Copy.impl_witness.dff, element0 [concrete = constants.%UInt.as.Copy.impl.Op.028]
// CHECK:STDOUT:     %bound_method.loc14_1.3: <bound method> = bound_method %.loc14_1.3, %impl.elem0.loc14_1.2 [concrete = constants.%UInt.as.Copy.impl.Op.bound]
// CHECK:STDOUT:     %specific_fn.loc14_1.2: <specific function> = specific_function %impl.elem0.loc14_1.2, @UInt.as.Copy.impl.Op(constants.%int_1.5b8) [concrete = constants.%UInt.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc14_1.4: <bound method> = bound_method %.loc14_1.3, %specific_fn.loc14_1.2 [concrete = constants.%bound_method.357]
// CHECK:STDOUT:     %UInt.as.Copy.impl.Op.call: init %u1 = call %bound_method.loc14_1.4(%.loc14_1.3) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc14_1.5: ref @Opt.%Opt (%Opt.bb7) = temporary_storage
// CHECK:STDOUT:     %.loc14_1.6: ref %u1 = class_element_access %.loc14_1.5, element0
// CHECK:STDOUT:     %.loc14_1.7: init %u1 to %.loc14_1.6 = in_place_init %UInt.as.Copy.impl.Op.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc14_1.8: ref @Opt.%.loc14_1.14 (%.43d) = class_element_access %.loc14_1.5, element1
// CHECK:STDOUT:     %uninit.loc14_1.1: @Opt.%.loc14_1.14 (%.43d) = uninitialized_value [symbolic = %uninit.loc14_1.2 (constants.%uninit.548)]
// CHECK:STDOUT:     %.loc14_1.9: init @Opt.%.loc14_1.14 (%.43d) to %.loc14_1.8 = in_place_init %uninit.loc14_1.1 [symbolic = %uninit.loc14_1.2 (constants.%uninit.548)]
// CHECK:STDOUT:     %.loc14_1.10: init @Opt.%Opt (%Opt.bb7) to %.loc14_1.5 = class_init (%.loc14_1.7, %.loc14_1.9) [symbolic = %Opt.val (constants.%Opt.val.c6a)]
// CHECK:STDOUT:     %.loc14_1.11: init @Opt.%Opt (%Opt.bb7) = converted %.loc14_1.4, %.loc14_1.10 [symbolic = %Opt.val (constants.%Opt.val.c6a)]
// CHECK:STDOUT:     %.loc14_1.12: ref @Opt.%Opt (%Opt.bb7) = temporary %.loc14_1.5, %.loc14_1.11 [symbolic = %.loc14_1.15 (constants.%.c88)]
// CHECK:STDOUT:     %.loc14_1.13: @Opt.%Opt (%Opt.bb7) = acquire_value %.loc14_1.12 [symbolic = %Opt.val (constants.%Opt.val.c6a)]
// CHECK:STDOUT:     %None: @Opt.%Opt (%Opt.bb7) = alias_binding None, %.loc14_1.13 [symbolic = %Opt.val (constants.%Opt.val.c6a)]
// CHECK:STDOUT:     complete_type_witness = %complete_type.loc14_1.1
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%Opt.bb7
// CHECK:STDOUT:     .T = <poisoned>
// CHECK:STDOUT:     .Some = generated.%Opt.Some.decl
// CHECK:STDOUT:     .None = %None
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Opt.Some(@Opt.%T.loc11_13.2: type) {
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0 [symbolic = %T (constants.%T.d9f)]
// CHECK:STDOUT:   %pattern_type.loc11_21.1: type = pattern_type %T [symbolic = %pattern_type.loc11_21.1 (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %_.param_patt.loc11_21.2: @Opt.Some.%pattern_type.loc11_21.1 (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %_.param_patt.loc11_21.2 (constants.%_.param_patt.79b)]
// CHECK:STDOUT:   %_.patt.loc11_21.2: @Opt.Some.%pattern_type.loc11_21.1 (%pattern_type.e6836e.1) = wrapper_binding_pattern _, %_.param_patt.loc11_21.2 [symbolic = %_.patt.loc11_21.2 (constants.%_.patt.2a8)]
// CHECK:STDOUT:   %Opt.loc11_21.1: type = class_type @Opt, @Opt(%T) [symbolic = %Opt.loc11_21.1 (constants.%Opt.bb7)]
// CHECK:STDOUT:   %.loc11_21.9: Core.Form = init_form %Opt.loc11_21.1 [symbolic = %.loc11_21.9 (constants.%.309)]
// CHECK:STDOUT:   %pattern_type.loc11_21.2: type = pattern_type %Opt.loc11_21.1 [symbolic = %pattern_type.loc11_21.2 (constants.%pattern_type.491)]
// CHECK:STDOUT:   %return.param_patt.loc11_21.2: @Opt.Some.%pattern_type.loc11_21.2 (%pattern_type.491) = out_param_pattern [symbolic = %return.param_patt.loc11_21.2 (constants.%return.param_patt.baa)]
// CHECK:STDOUT:   %return.patt.loc11_21.2: @Opt.Some.%pattern_type.loc11_21.2 (%pattern_type.491) = return_slot_pattern %return.param_patt.loc11_21.2, %Opt.loc11_21.1 [symbolic = %return.patt.loc11_21.2 (constants.%return.patt.e19)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc11_21.1: <witness> = require_complete_type %T [symbolic = %require_complete.loc11_21.1 (constants.%require_complete.4b70cb.1)]
// CHECK:STDOUT:   %require_complete.loc11_21.2: <witness> = require_complete_type %Opt.loc11_21.1 [symbolic = %require_complete.loc11_21.2 (constants.%require_complete.d15)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T) [symbolic = %tuple.type (constants.%tuple.type.54b)]
// CHECK:STDOUT:   %.loc11_21.10: type = custom_layout_type {size=0, align=0, .Some@0: @Opt.Some.%tuple.type (%tuple.type.54b)} [symbolic = %.loc11_21.10 (constants.%.43d)]
// CHECK:STDOUT:   %uninit.loc11_21.2: @Opt.Some.%.loc11_21.10 (%.43d) = uninitialized_value [symbolic = %uninit.loc11_21.2 (constants.%uninit.548)]
// CHECK:STDOUT:   %Opt.val: @Opt.Some.%Opt.loc11_21.1 (%Opt.bb7) = struct_value (constants.%int_0.97a, %uninit.loc11_21.2) [symbolic = %Opt.val (constants.%Opt.val.cc8)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%_.param: @Opt.Some.%T (%T.d9f)) -> out %return.param: @Opt.Some.%Opt.loc11_21.1 (%Opt.bb7) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %.loc11_21.1: ref %u1 = class_element_access %return.param, element0
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:     %bound_method.loc11_21.1: <bound method> = bound_method %int_0, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:     %bound_method.loc11_21.2: <bound method> = bound_method %int_0, %specific_fn [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc11_21.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc11_21.2: init %u1 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc11_21.3: init %u1 to %.loc11_21.1 = in_place_init %.loc11_21.2 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc11_21.4: ref @Opt.Some.%.loc11_21.10 (%.43d) = class_element_access %return.param, element1
// CHECK:STDOUT:     %.loc11_21.5: ref @Opt.Some.%tuple.type (%tuple.type.54b) = class_element_access %.loc11_21.4, element0
// CHECK:STDOUT:     %.loc12_17.1: init @Opt.Some.%tuple.type (%tuple.type.54b) to %.loc11_21.5 = tuple_init (%_.param)
// CHECK:STDOUT:     %uninit.loc11_21.1: @Opt.Some.%.loc11_21.10 (%.43d) = uninitialized_value [symbolic = %uninit.loc11_21.2 (constants.%uninit.548)]
// CHECK:STDOUT:     %.loc11_21.6: init @Opt.Some.%.loc11_21.10 (%.43d) to %.loc11_21.4 = in_place_init %uninit.loc11_21.1 [symbolic = %uninit.loc11_21.2 (constants.%uninit.548)]
// CHECK:STDOUT:     %.loc11_21.7: init @Opt.Some.%Opt.loc11_21.1 (%Opt.bb7) to %return.param = class_init (%.loc11_21.3, %.loc11_21.6) [symbolic = %Opt.val (constants.%Opt.val.cc8)]
// CHECK:STDOUT:     %.loc11_21.8: init @Opt.Some.%Opt.loc11_21.1 (%Opt.bb7) = update_init %.loc11_21.7, %.loc12_17.1
// CHECK:STDOUT:     %tuple.elem0: ref @Opt.Some.%T (%T.d9f) = tuple_access %.loc11_21.5, element0
// CHECK:STDOUT:     %.loc12_17.2: init @Opt.Some.%T (%T.d9f) to %tuple.elem0 = in_place_init %_.param
// CHECK:STDOUT:     return %.loc11_21.8 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Sign(%o.param: %Opt.90b) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %o.ref: %Opt.90b = name_ref o, %o
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %v.patt: %pattern_type.d94 = value_binding_pattern v [concrete = constants.%v.patt]
// CHECK:STDOUT:     %.loc18_17: %pattern_type.6e0 = tuple_pattern (%v.patt) [concrete = constants.%.d4d]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc18_24: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc18_24.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc18_24.1: <bound method> = bound_method %int_0.loc18_24, %impl.elem0.loc18_24.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:   %specific_fn.loc18_24.1: <specific function> = specific_function %impl.elem0.loc18_24.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc18_24.2: <bound method> = bound_method %int_0.loc18_24, %specific_fn.loc18_24.1 [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18_24: init %u1 = call %bound_method.loc18_24.2(%int_0.loc18_24) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc18_24.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18_24 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc18_24.2: %u1 = converted %int_0.loc18_24, %.loc18_24.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc18_24.3: ref %u1 = class_element_access %o.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc18_24.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc18_24.3: <bound method> = bound_method %.loc18_24.2, %impl.elem0.loc18_24.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.fd1]
// CHECK:STDOUT:   %specific_fn.loc18_24.2: <specific function> = specific_function %impl.elem0.loc18_24.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc18_24.4: <bound method> = bound_method %.loc18_24.2, %specific_fn.loc18_24.2 [concrete = constants.%bound_method.c5d]
// CHECK:STDOUT:   %.loc18_24.4: %u1 = acquire_value %.loc18_24.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc18: init bool = call %bound_method.loc18_24.4(%.loc18_24.2, %.loc18_24.4)
// CHECK:STDOUT:   %.loc18_24.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc18
// CHECK:STDOUT:   %.loc18_24.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc18, %.loc18_24.5
// CHECK:STDOUT:   if %.loc18_24.6 br !.loc18_24.1 else br !.loc18_24.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc18_24.1:
// CHECK:STDOUT:   %.loc18_24.7: ref %.ece0 = class_element_access %o.ref, element1
// CHECK:STDOUT:   %.loc18_24.8: ref %tuple.type.294 = class_element_access %.loc18_24.7, element0
// CHECK:STDOUT:   %tuple.elem0.loc18: ref %i32 = tuple_access %.loc18_24.8, element0
// CHECK:STDOUT:   %.loc18_24.9: %i32 = acquire_value %tuple.elem0.loc18
// CHECK:STDOUT:   %i32.loc18: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %v: %i32 = wrapper_binding v, %.loc18_24.9
// CHECK:STDOUT:   %v.ref.loc18_28: %i32 = name_ref v, %v
// CHECK:STDOUT:   %int_0.loc18_32: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem2: %.67e = impl_witness_access constants.%OrderedWith.impl_witness.42d, element2 [concrete = constants.%Int.as.OrderedWith.impl.Greater.6a3833.2]
// CHECK:STDOUT:   %bound_method.loc18_30.1: <bound method> = bound_method %v.ref.loc18_28, %impl.elem2
// CHECK:STDOUT:   %specific_fn.loc18_30: <specific function> = specific_function %impl.elem2, @Int.as.OrderedWith.impl.Greater.2(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.OrderedWith.impl.Greater.specific_fn.2462f0.1]
// CHECK:STDOUT:   %bound_method.loc18_30.2: <bound method> = bound_method %v.ref.loc18_28, %specific_fn.loc18_30
// CHECK:STDOUT:   %.loc18_30.1: %Int.as.OrderedWith.impl.Greater.type.812bb6.1 = specific_constant imports.%Core.Greater.598, @Int.as.OrderedWith.impl.e36(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.OrderedWith.impl.Greater.6a3833.1]
// CHECK:STDOUT:   %Greater.ref: %Int.as.OrderedWith.impl.Greater.type.812bb6.1 = name_ref Greater, %.loc18_30.1 [concrete = constants.%Int.as.OrderedWith.impl.Greater.6a3833.1]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.bound: <bound method> = bound_method %v.ref.loc18_28, %Greater.ref
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.specific_fn: <specific function> = specific_function %Greater.ref, @Int.as.OrderedWith.impl.Greater.3(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.OrderedWith.impl.Greater.specific_fn.2462f0.2]
// CHECK:STDOUT:   %bound_method.loc18_30.3: <bound method> = bound_method %v.ref.loc18_28, %Int.as.OrderedWith.impl.Greater.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc18_32: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc18_32.1: <bound method> = bound_method %int_0.loc18_32, %impl.elem0.loc18_32 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc18_32: <specific function> = specific_function %impl.elem0.loc18_32, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc18_32.2: <bound method> = bound_method %int_0.loc18_32, %specific_fn.loc18_32 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18_32: init %i32 = call %bound_method.loc18_32.2(%int_0.loc18_32) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc18_32.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18_32 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc18_32.2: %i32 = converted %int_0.loc18_32, %.loc18_32.1 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.call: init bool = call %bound_method.loc18_30.3(%v.ref.loc18_28, %.loc18_32.2)
// CHECK:STDOUT:   %.loc18_30.2: bool = value_of_initializer %Int.as.OrderedWith.impl.Greater.call
// CHECK:STDOUT:   %.loc18_30.3: bool = converted %Int.as.OrderedWith.impl.Greater.call, %.loc18_30.2
// CHECK:STDOUT:   if %.loc18_30.3 br !.loc18_33 else br !.loc18_24.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc18_33:
// CHECK:STDOUT:   %v.ref.loc18_47: %i32 = name_ref v, %v
// CHECK:STDOUT:   %impl.elem0.loc18_47: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc18_47.1: <bound method> = bound_method %v.ref.loc18_47, %impl.elem0.loc18_47
// CHECK:STDOUT:   %specific_fn.loc18_47: <specific function> = specific_function %impl.elem0.loc18_47, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc18_47.2: <bound method> = bound_method %v.ref.loc18_47, %specific_fn.loc18_47
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc18_47.2(%v.ref.loc18_47)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc18_24.2:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %w.patt: %pattern_type.d94 = value_binding_pattern w [concrete = constants.%w.patt]
// CHECK:STDOUT:     %.loc19_17: %pattern_type.6e0 = tuple_pattern (%w.patt) [concrete = constants.%.1f6]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc19: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc19_24.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc19_24.1: <bound method> = bound_method %int_0.loc19, %impl.elem0.loc19_24.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:   %specific_fn.loc19_24.1: <specific function> = specific_function %impl.elem0.loc19_24.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc19_24.2: <bound method> = bound_method %int_0.loc19, %specific_fn.loc19_24.1 [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19_24: init %u1 = call %bound_method.loc19_24.2(%int_0.loc19) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc19_24.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19_24 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc19_24.2: %u1 = converted %int_0.loc19, %.loc19_24.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc19_24.3: ref %u1 = class_element_access %o.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc19_24.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc19_24.3: <bound method> = bound_method %.loc19_24.2, %impl.elem0.loc19_24.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.fd1]
// CHECK:STDOUT:   %specific_fn.loc19_24.2: <specific function> = specific_function %impl.elem0.loc19_24.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc19_24.4: <bound method> = bound_method %.loc19_24.2, %specific_fn.loc19_24.2 [concrete = constants.%bound_method.c5d]
// CHECK:STDOUT:   %.loc19_24.4: %u1 = acquire_value %.loc19_24.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc19: init bool = call %bound_method.loc19_24.4(%.loc19_24.2, %.loc19_24.4)
// CHECK:STDOUT:   %.loc19_24.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc19
// CHECK:STDOUT:   %.loc19_24.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc19, %.loc19_24.5
// CHECK:STDOUT:   if %.loc19_24.6 br !match.case.then.loc19 else br !match.case.else.loc19
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc19:
// CHECK:STDOUT:   %.loc19_24.7: ref %.ece0 = class_element_access %o.ref, element1
// CHECK:STDOUT:   %.loc19_24.8: ref %tuple.type.294 = class_element_access %.loc19_24.7, element0
// CHECK:STDOUT:   %tuple.elem0.loc19: ref %i32 = tuple_access %.loc19_24.8, element0
// CHECK:STDOUT:   %.loc19_24.9: %i32 = acquire_value %tuple.elem0.loc19
// CHECK:STDOUT:   %i32.loc19: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %w: %i32 = wrapper_binding w, %.loc19_24.9
// CHECK:STDOUT:   %w.ref: %i32 = name_ref w, %w
// CHECK:STDOUT:   %int_1.loc19: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1.loc19: %.2e1 = impl_witness_access constants.%SubWith.impl_witness.ddd, element1 [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.2]
// CHECK:STDOUT:   %bound_method.loc19_38.1: <bound method> = bound_method %w.ref, %impl.elem1.loc19
// CHECK:STDOUT:   %specific_fn.loc19_38: <specific function> = specific_function %impl.elem1.loc19, @Int.as.SubWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.specific_fn.ea7552.1]
// CHECK:STDOUT:   %bound_method.loc19_38.2: <bound method> = bound_method %w.ref, %specific_fn.loc19_38
// CHECK:STDOUT:   %.loc19_38: %Int.as.SubWith.impl.Op.type.1d0fca.1 = specific_constant imports.%Core.Op.21a, @Int.as.SubWith.impl.393(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.SubWith.impl.Op.type.1d0fca.1 = name_ref Op, %.loc19_38 [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.1]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.bound: <bound method> = bound_method %w.ref, %Op.ref
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.SubWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.specific_fn.ea7552.2]
// CHECK:STDOUT:   %bound_method.loc19_38.3: <bound method> = bound_method %w.ref, %Int.as.SubWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc19_40: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc19_40.1: <bound method> = bound_method %int_1.loc19, %impl.elem0.loc19_40 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc19_40: <specific function> = specific_function %impl.elem0.loc19_40, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc19_40.2: <bound method> = bound_method %int_1.loc19, %specific_fn.loc19_40 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19_40: init %i32 = call %bound_method.loc19_40.2(%int_1.loc19) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc19_40.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19_40 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc19_40.2: %i32 = converted %int_1.loc19, %.loc19_40.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.call: init %i32 = call %bound_method.loc19_38.3(%w.ref, %.loc19_40.2)
// CHECK:STDOUT:   return %Int.as.SubWith.impl.Op.call
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc19:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.52f = expr_pattern %None.ref [concrete] in {
// CHECK:STDOUT:       %.loc20_10.2: %Opt.90b = specific_constant @Opt.%None, @Opt(constants.%i32) [concrete = constants.%Opt.val.306]
// CHECK:STDOUT:       %None.ref: %Opt.90b = name_ref None, %.loc20_10.2 [concrete = constants.%Opt.val.306]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc20_10.1: %Opt.90b = splice_block %None.ref [concrete = constants.%Opt.val.306] {
// CHECK:STDOUT:     %.loc20_10.2: %Opt.90b = specific_constant @Opt.%None, @Opt(constants.%i32) [concrete = constants.%Opt.val.306]
// CHECK:STDOUT:     %None.ref: %Opt.90b = name_ref None, %.loc20_10.2 [concrete = constants.%Opt.val.306]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_1.loc20: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc20_16.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc20_16.1: <bound method> = bound_method %int_1.loc20, %impl.elem0.loc20_16.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc20_16.1: <specific function> = specific_function %impl.elem0.loc20_16.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc20_16.2: <bound method> = bound_method %int_1.loc20, %specific_fn.loc20_16.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20_16: init %u1 = call %bound_method.loc20_16.2(%int_1.loc20) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc20_16.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20_16 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc20_16.2: %u1 = converted %int_1.loc20, %.loc20_16.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc20_16.3: ref %u1 = class_element_access %o.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc20_16.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc20_16.3: <bound method> = bound_method %.loc20_16.2, %impl.elem0.loc20_16.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:   %specific_fn.loc20_16.2: <specific function> = specific_function %impl.elem0.loc20_16.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc20_16.4: <bound method> = bound_method %.loc20_16.2, %specific_fn.loc20_16.2 [concrete = constants.%bound_method.6e8]
// CHECK:STDOUT:   %.loc20_16.4: %u1 = acquire_value %.loc20_16.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc20: init bool = call %bound_method.loc20_16.4(%.loc20_16.2, %.loc20_16.4)
// CHECK:STDOUT:   %.loc20_16.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc20
// CHECK:STDOUT:   %.loc20_16.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc20, %.loc20_16.5
// CHECK:STDOUT:   if %.loc20_16.6 br !match.case.then.loc20 else br !match.case.else.loc20
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc20:
// CHECK:STDOUT:   %int_10: Core.IntLiteral = int_value 10 [concrete = constants.%int_10]
// CHECK:STDOUT:   %impl.elem1.loc20: %.325 = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %bound_method.loc20_28: <bound method> = bound_method %int_10, %impl.elem1.loc20 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound.a54]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.call.loc20: init Core.IntLiteral = call %bound_method.loc20_28(%int_10) [concrete = constants.%int_-10.06d]
// CHECK:STDOUT:   %impl.elem0.loc20_31: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc20_31.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call.loc20, %impl.elem0.loc20_31 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.7dd]
// CHECK:STDOUT:   %specific_fn.loc20_31: <specific function> = specific_function %impl.elem0.loc20_31, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc20_31.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call.loc20, %specific_fn.loc20_31 [concrete = constants.%bound_method.11b]
// CHECK:STDOUT:   %.loc20_28.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call.loc20 [concrete = constants.%int_-10.06d]
// CHECK:STDOUT:   %.loc20_28.2: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call.loc20, %.loc20_28.1 [concrete = constants.%int_-10.06d]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20_31: init %i32 = call %bound_method.loc20_31.2(%.loc20_28.2) [concrete = constants.%int_-10.bee]
// CHECK:STDOUT:   %.loc20_31: init %i32 = converted %Core.IntLiteral.as.Negate.impl.Op.call.loc20, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20_31 [concrete = constants.%int_-10.bee]
// CHECK:STDOUT:   return %.loc20_31
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc20:
// CHECK:STDOUT:   br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT: !match.done:
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %impl.elem1.loc23: %.325 = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %bound_method.loc23_10: <bound method> = bound_method %int_2, %impl.elem1.loc23 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound.97e]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.call.loc23: init Core.IntLiteral = call %bound_method.loc23_10(%int_2) [concrete = constants.%int_-2.962]
// CHECK:STDOUT:   %impl.elem0.loc23: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc23_12.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call.loc23, %impl.elem0.loc23 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.7b5]
// CHECK:STDOUT:   %specific_fn.loc23: <specific function> = specific_function %impl.elem0.loc23, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc23_12.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call.loc23, %specific_fn.loc23 [concrete = constants.%bound_method.8f8]
// CHECK:STDOUT:   %.loc23_10.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call.loc23 [concrete = constants.%int_-2.962]
// CHECK:STDOUT:   %.loc23_10.2: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call.loc23, %.loc23_10.1 [concrete = constants.%int_-2.962]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23: init %i32 = call %bound_method.loc23_12.2(%.loc23_10.2) [concrete = constants.%int_-2.4dd]
// CHECK:STDOUT:   %.loc23_12: init %i32 = converted %Core.IntLiteral.as.Negate.impl.Op.call.loc23, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23 [concrete = constants.%int_-2.4dd]
// CHECK:STDOUT:   return %.loc23_12
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Opt.ref.loc27_21: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:   %i32.loc27_25: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Opt.loc27_28: type = class_type @Opt, @Opt(constants.%i32) [concrete = constants.%Opt.90b]
// CHECK:STDOUT:   %.loc27_29: %Opt.Some.type.dcb = specific_constant generated.%Opt.Some.decl, @Opt(constants.%i32) [concrete = constants.%Opt.Some.639]
// CHECK:STDOUT:   %Some.ref: %Opt.Some.type.dcb = name_ref Some, %.loc27_29 [concrete = constants.%Opt.Some.639]
// CHECK:STDOUT:   %int_7.loc27: Core.IntLiteral = int_value 7 [concrete = constants.%int_7.29f]
// CHECK:STDOUT:   %Opt.Some.specific_fn: <specific function> = specific_function %Some.ref, @Opt.Some(constants.%i32) [concrete = constants.%Opt.Some.specific_fn]
// CHECK:STDOUT:   %.loc27_36.1: ref %Opt.90b = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc27: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc27_35.1: <bound method> = bound_method %int_7.loc27, %impl.elem0.loc27 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.981]
// CHECK:STDOUT:   %specific_fn.loc27: <specific function> = specific_function %impl.elem0.loc27, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc27_35.2: <bound method> = bound_method %int_7.loc27, %specific_fn.loc27 [concrete = constants.%bound_method.4f6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc27: init %i32 = call %bound_method.loc27_35.2(%int_7.loc27) [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc27_35.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc27 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc27_35.2: %i32 = converted %int_7.loc27, %.loc27_35.1 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %Opt.Some.call: init %Opt.90b to %.loc27_36.1 = call %Opt.Some.specific_fn(%.loc27_35.2)
// CHECK:STDOUT:   %.loc27_36.2: ref %Opt.90b = temporary %.loc27_36.1, %Opt.Some.call
// CHECK:STDOUT:   %.loc27_36.3: %Opt.90b = acquire_value %.loc27_36.2
// CHECK:STDOUT:   %.loc27_17: type = splice_block %Opt.loc27_17 [concrete = constants.%Opt.90b] {
// CHECK:STDOUT:     %Opt.ref.loc27_10: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:     %i32.loc27_14: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %Opt.loc27_17: type = class_type @Opt, @Opt(constants.%i32) [concrete = constants.%Opt.90b]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %s: %Opt.90b = wrapper_binding s, %.loc27_36.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %s.patt: %pattern_type.52f = value_binding_pattern s [concrete = constants.%s.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Sign.ref: %Sign.type = name_ref Sign, file.%Sign.decl [concrete = constants.%Sign]
// CHECK:STDOUT:   %s.ref: %Opt.90b = name_ref s, %s
// CHECK:STDOUT:   %Sign.call: init %i32 = call %Sign.ref(%s.ref)
// CHECK:STDOUT:   %int_7.loc28: Core.IntLiteral = int_value 7 [concrete = constants.%int_7.29f]
// CHECK:STDOUT:   %impl.elem1: %.2e1 = impl_witness_access constants.%SubWith.impl_witness.ddd, element1 [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.2]
// CHECK:STDOUT:   %bound_method.loc28_18.1: <bound method> = bound_method %Sign.call, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc28_18: <specific function> = specific_function %impl.elem1, @Int.as.SubWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.specific_fn.ea7552.1]
// CHECK:STDOUT:   %bound_method.loc28_18.2: <bound method> = bound_method %Sign.call, %specific_fn.loc28_18
// CHECK:STDOUT:   %.loc28_16.1: %i32 = value_of_initializer %Sign.call
// CHECK:STDOUT:   %.loc28_16.2: %i32 = converted %Sign.call, %.loc28_16.1
// CHECK:STDOUT:   %.loc28_18: %Int.as.SubWith.impl.Op.type.1d0fca.1 = specific_constant imports.%Core.Op.21a, @Int.as.SubWith.impl.393(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.SubWith.impl.Op.type.1d0fca.1 = name_ref Op, %.loc28_18 [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.1]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.bound: <bound method> = bound_method %.loc28_16.2, %Op.ref
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.SubWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.specific_fn.ea7552.2]
// CHECK:STDOUT:   %bound_method.loc28_18.3: <bound method> = bound_method %.loc28_16.2, %Int.as.SubWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc28: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc28_20.1: <bound method> = bound_method %int_7.loc28, %impl.elem0.loc28 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.981]
// CHECK:STDOUT:   %specific_fn.loc28_20: <specific function> = specific_function %impl.elem0.loc28, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc28_20.2: <bound method> = bound_method %int_7.loc28, %specific_fn.loc28_20 [concrete = constants.%bound_method.4f6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc28: init %i32 = call %bound_method.loc28_20.2(%int_7.loc28) [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc28_20.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc28 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc28_20.2: %i32 = converted %int_7.loc28, %.loc28_20.1 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.call: init %i32 = call %bound_method.loc28_18.3(%.loc28_16.2, %.loc28_20.2)
// CHECK:STDOUT:   return %Int.as.SubWith.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_36.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_36.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_36.3(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_36.4(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_36.5(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_36.6(%self.param: ref %.ece0) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_36.7(%self.param: ref %struct_type.discriminant.payload.023) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_36.8(%self.param: ref %Opt.90b) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Opt(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc11_13.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc11_13.1 => constants.%T.d9f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Opt.Some(constants.%T.d9f) {
// CHECK:STDOUT:   %T => constants.%T.d9f
// CHECK:STDOUT:   %pattern_type.loc11_21.1 => constants.%pattern_type.e6836e.1
// CHECK:STDOUT:   %_.param_patt.loc11_21.2 => constants.%_.param_patt.79b
// CHECK:STDOUT:   %_.patt.loc11_21.2 => constants.%_.patt.2a8
// CHECK:STDOUT:   %Opt.loc11_21.1 => constants.%Opt.bb7
// CHECK:STDOUT:   %.loc11_21.9 => constants.%.309
// CHECK:STDOUT:   %pattern_type.loc11_21.2 => constants.%pattern_type.491
// CHECK:STDOUT:   %return.param_patt.loc11_21.2 => constants.%return.param_patt.baa
// CHECK:STDOUT:   %return.patt.loc11_21.2 => constants.%return.patt.e19
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Opt(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc11_13.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc11_13.1 => constants.%i32
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %value.param_patt => constants.%value.param_patt.2ad
// CHECK:STDOUT:   %value.patt => constants.%value.patt.f70
// CHECK:STDOUT:   %require_complete.loc12 => constants.%complete_type.f8a
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.294
// CHECK:STDOUT:   %.loc14_1.14 => constants.%.ece0
// CHECK:STDOUT:   %struct_type.discriminant.payload => constants.%struct_type.discriminant.payload.023
// CHECK:STDOUT:   %complete_type.loc14_1.2 => constants.%complete_type.fa8
// CHECK:STDOUT:   %Opt.Some.type => constants.%Opt.Some.type.dcb
// CHECK:STDOUT:   %Opt.Some => constants.%Opt.Some.639
// CHECK:STDOUT:   %Opt => constants.%Opt.90b
// CHECK:STDOUT:   %require_complete.loc14 => constants.%complete_type.fa8
// CHECK:STDOUT:   %uninit.loc14_1.2 => constants.%uninit.96b
// CHECK:STDOUT:   %Opt.val => constants.%Opt.val.306
// CHECK:STDOUT:   %.loc14_1.15 => constants.%.faa
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Opt.Some(constants.%i32) {
// CHECK:STDOUT:   %T => constants.%i32
// CHECK:STDOUT:   %pattern_type.loc11_21.1 => constants.%pattern_type.d94
// CHECK:STDOUT:   %_.param_patt.loc11_21.2 => constants.%_.param_patt.477
// CHECK:STDOUT:   %_.patt.loc11_21.2 => constants.%_.patt.493
// CHECK:STDOUT:   %Opt.loc11_21.1 => constants.%Opt.90b
// CHECK:STDOUT:   %.loc11_21.9 => constants.%.26f
// CHECK:STDOUT:   %pattern_type.loc11_21.2 => constants.%pattern_type.52f
// CHECK:STDOUT:   %return.param_patt.loc11_21.2 => constants.%return.param_patt.b9f
// CHECK:STDOUT:   %return.patt.loc11_21.2 => constants.%return.patt.d30
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc11_21.1 => constants.%complete_type.f8a
// CHECK:STDOUT:   %require_complete.loc11_21.2 => constants.%complete_type.fa8
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.294
// CHECK:STDOUT:   %.loc11_21.10 => constants.%.ece0
// CHECK:STDOUT:   %uninit.loc11_21.2 => constants.%uninit.96b
// CHECK:STDOUT:   %Opt.val => constants.%Opt.val.a68
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- binding_conversion.carbon = $binding_conversion
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Opt.type: type = parameterized_class_name_type @Opt [concrete]
// CHECK:STDOUT:   %Opt.generic: %Opt.type = struct_value () [concrete]
// CHECK:STDOUT:   %Opt.bb7: type = class_type @Opt, @Opt(%T.d9f) [symbolic]
// CHECK:STDOUT:   %pattern_type.e6836e.1: type = pattern_type %T.d9f [symbolic]
// CHECK:STDOUT:   %value.param_patt.6cd: %pattern_type.e6836e.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %value.patt.79a: %pattern_type.e6836e.1 = wrapper_binding_pattern value, %value.param_patt.6cd [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %require_complete.4b70cb.1: <witness> = require_complete_type %T.d9f [symbolic]
// CHECK:STDOUT:   %tuple.type.54b: type = tuple_type (%T.d9f) [symbolic]
// CHECK:STDOUT:   %.43d: type = custom_layout_type {size=0, align=0, .Some@0: %tuple.type.54b} [symbolic]
// CHECK:STDOUT:   %struct_type.discriminant.payload.099: type = struct_type {.discriminant: %u1, .payload: %.43d} [symbolic]
// CHECK:STDOUT:   %complete_type.d0d: <witness> = complete_type_witness %struct_type.discriminant.payload.099 [symbolic]
// CHECK:STDOUT:   %struct_type.discriminant: type = struct_type {.discriminant: %u1} [concrete]
// CHECK:STDOUT:   %_.param_patt.79b: %pattern_type.e6836e.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %_.patt.2a8: %pattern_type.e6836e.1 = wrapper_binding_pattern _, %_.param_patt.79b [symbolic]
// CHECK:STDOUT:   %.309: Core.Form = init_form %Opt.bb7 [symbolic]
// CHECK:STDOUT:   %pattern_type.491: type = pattern_type %Opt.bb7 [symbolic]
// CHECK:STDOUT:   %return.param_patt.baa: %pattern_type.491 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.e19: %pattern_type.491 = return_slot_pattern %return.param_patt.baa, %Opt.bb7 [symbolic]
// CHECK:STDOUT:   %Opt.Some.type.949: type = fn_type @Opt.Some, @Opt(%T.d9f) [symbolic]
// CHECK:STDOUT:   %Opt.Some.727: %Opt.Some.type.949 = struct_value () [symbolic]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %require_complete.d15: <witness> = require_complete_type %Opt.bb7 [symbolic]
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
// CHECK:STDOUT:   %uninit.548: %.43d = uninitialized_value [symbolic]
// CHECK:STDOUT:   %Opt.val.cc8: %Opt.bb7 = struct_value (%int_0.97a, %uninit.548) [symbolic]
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
// CHECK:STDOUT:   %Opt.val.c6a: %Opt.bb7 = struct_value (%int_1.5c2, %uninit.548) [symbolic]
// CHECK:STDOUT:   %.c88: ref %Opt.bb7 = temporary invalid, %Opt.val.c6a [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Opt.90b: type = class_type @Opt, @Opt(%i32) [concrete]
// CHECK:STDOUT:   %pattern_type.52f: type = pattern_type %Opt.90b [concrete]
// CHECK:STDOUT:   %o.param_patt: %pattern_type.52f = value_param_pattern [concrete]
// CHECK:STDOUT:   %o.patt: %pattern_type.52f = wrapper_binding_pattern o, %o.param_patt [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %.baa: Core.Form = init_form %i64 [concrete]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %return.param_patt.e00: %pattern_type.c0e = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.e8c: %pattern_type.c0e = return_slot_pattern %return.param_patt.e00, %i64 [concrete]
// CHECK:STDOUT:   %Widen.type: type = fn_type @Widen [concrete]
// CHECK:STDOUT:   %Widen: %Widen.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %value.param_patt.2ad: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %value.patt.f70: %pattern_type.d94 = wrapper_binding_pattern value, %value.param_patt.2ad [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.ece: type = custom_layout_type {size=4, align=4, .Some@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.023: type = struct_type {.discriminant: %u1, .payload: %.ece} [concrete]
// CHECK:STDOUT:   %complete_type.fa8: <witness> = complete_type_witness %struct_type.discriminant.payload.023 [concrete]
// CHECK:STDOUT:   %Opt.Some.type.dcb: type = fn_type @Opt.Some, @Opt(%i32) [concrete]
// CHECK:STDOUT:   %Opt.Some.639: %Opt.Some.type.dcb = struct_value () [concrete]
// CHECK:STDOUT:   %uninit.96b: %.ece = uninitialized_value [concrete]
// CHECK:STDOUT:   %Opt.val.306: %Opt.90b = struct_value (%int_1.5c2, %uninit.96b) [concrete]
// CHECK:STDOUT:   %.faa: ref %Opt.90b = temporary invalid, %Opt.val.306 [concrete]
// CHECK:STDOUT:   %v.patt: %pattern_type.c0e = value_binding_pattern v [concrete]
// CHECK:STDOUT:   %tuple.type.27c: type = tuple_type (%i64) [concrete]
// CHECK:STDOUT:   %pattern_type.a0f: type = pattern_type %tuple.type.27c [concrete]
// CHECK:STDOUT:   %.f05: %pattern_type.a0f = tuple_pattern (%v.patt) [concrete]
// CHECK:STDOUT:   %EqWith.type.ddb: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %EqWith.type.a25: type = facet_type <@EqWith, @EqWith(Core.IntLiteral)> [concrete]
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
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %Int.f670f2.2: type = class_type @Int, @Int(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.e61: type = facet_type <@IntFitsIn, @IntFitsIn(%Int.f670f2.2) & @AnyInt> [symbolic]
// CHECK:STDOUT:   %From.776: %facet_type.e61 = symbolic_binding From, 1 [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.type.021: type = fn_type @From.as_type.as.ImplicitAs.impl.Convert, @From.as_type.as.ImplicitAs.impl(%To.586, %From.776) [symbolic]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.c43: %From.as_type.as.ImplicitAs.impl.Convert.type.021 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.type.9fe: type = fn_type @Int.as.AnyInt.impl.AsInt, @Int.as.AnyInt.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AnyInt.impl.AsInt.c51: %Int.as.AnyInt.impl.AsInt.type.9fe = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.47e: type = facet_type <@IntFitsIn, @IntFitsIn(%i64) & @AnyInt> [concrete]
// CHECK:STDOUT:   %custom_witness.824: <witness> = custom_witness (), @IntFitsIn, @IntFitsIn(%i64) [concrete]
// CHECK:STDOUT:   %AnyInt.impl_witness.5e0: <witness> = impl_witness imports.%AnyInt.impl_witness_table, @Int.as.AnyInt.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value: %facet_type.47e = facet_value %i32, (%custom_witness.824, %AnyInt.impl_witness.5e0) [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.97b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.883, @From.as_type.as.ImplicitAs.impl(%int_64, %facet_value) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.9a1: %ImplicitAs.type.5a6 = facet_value %i32, (%ImplicitAs.impl_witness.97b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.41a: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet.9a1) [concrete]
// CHECK:STDOUT:   %.bad: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.41a, %ImplicitAs.facet.9a1 [concrete]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.type.de7: type = fn_type @From.as_type.as.ImplicitAs.impl.Convert, @From.as_type.as.ImplicitAs.impl(%int_64, %facet_value) [concrete]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.091: %From.as_type.as.ImplicitAs.impl.Convert.type.de7 = struct_value () [concrete]
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %From.as_type.as.ImplicitAs.impl.Convert.091, @From.as_type.as.ImplicitAs.impl.Convert(%int_64, %facet_value) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.705: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Copy.facet.46e: %Copy.type = facet_value %i64, (%Copy.impl_witness.705) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.751: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.46e) [concrete]
// CHECK:STDOUT:   %.85d: type = fn_type_with_self_type %Copy.WithSelf.Op.type.751, %Copy.facet.46e [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.49e: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.7f0: %Int.as.Copy.impl.Op.type.49e = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn.a7e: <specific function> = specific_function %Int.as.Copy.impl.Op.7f0, @Int.as.Copy.impl.Op(%int_64) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.aad: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %bound_method.6e8: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
// CHECK:STDOUT:   %Negate.type: type = facet_type <@Negate> [concrete]
// CHECK:STDOUT:   %Negate.impl_witness: <witness> = impl_witness imports.%Negate.impl_witness_table [concrete]
// CHECK:STDOUT:   %Negate.facet: %Negate.type = facet_value Core.IntLiteral, (%Negate.impl_witness) [concrete]
// CHECK:STDOUT:   %Negate.WithSelf.Op.type.43b: type = fn_type @Negate.WithSelf.Op, @Negate.WithSelf(%Negate.facet) [concrete]
// CHECK:STDOUT:   %.325: type = fn_type_with_self_type %Negate.WithSelf.Op.type.43b, %Negate.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.type: type = fn_type @Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op: %Core.IntLiteral.as.Negate.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.bound.619: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %int_-1.638: Core.IntLiteral = int_value -1 [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.352: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_64) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.864: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.352) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.6b9: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet.864) [concrete]
// CHECK:STDOUT:   %.b6d: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.6b9, %ImplicitAs.facet.864 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.125: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.125 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.225: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_64) [concrete]
// CHECK:STDOUT:   %bound_method.671: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87 [concrete]
// CHECK:STDOUT:   %int_-1.eb4: %i64 = int_value -1 [concrete]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.bound.97e: <bound method> = bound_method %int_2, %Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %int_-2.962: Core.IntLiteral = int_value -2 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.dea: <bound method> = bound_method %int_-2.962, %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e [concrete]
// CHECK:STDOUT:   %bound_method.fac: <bound method> = bound_method %int_-2.962, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87 [concrete]
// CHECK:STDOUT:   %int_-2.912: %i64 = int_value -2 [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Run.type: type = fn_type @Run [concrete]
// CHECK:STDOUT:   %Run: %Run.type = struct_value () [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.52f = value_binding_pattern s [concrete]
// CHECK:STDOUT:   %int_42.20e: Core.IntLiteral = int_value 42 [concrete]
// CHECK:STDOUT:   %_.param_patt.477: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %_.patt.493: %pattern_type.d94 = wrapper_binding_pattern _, %_.param_patt.477 [concrete]
// CHECK:STDOUT:   %.26f: Core.Form = init_form %Opt.90b [concrete]
// CHECK:STDOUT:   %return.param_patt.b9f: %pattern_type.52f = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.d30: %pattern_type.52f = return_slot_pattern %return.param_patt.b9f, %Opt.90b [concrete]
// CHECK:STDOUT:   %Opt.Some.specific_fn: <specific function> = specific_function %Opt.Some.639, @Opt.Some(%i32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d40: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet.d40 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8da: <bound method> = bound_method %int_42.20e, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.741: <bound method> = bound_method %int_42.20e, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_42.db5: %i32 = int_value 42 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.2: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %T.51d: %ImplicitAs.type.7163d0.2 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.type.12e310.1: type = fn_type @Int.as.EqWith.impl.NotEqual.3, @Int.as.EqWith.impl.959(%N, %T.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.09be3b.1: %Int.as.EqWith.impl.NotEqual.type.12e310.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.type.12e310.2: type = fn_type @Int.as.EqWith.impl.NotEqual.4, @Int.as.EqWith.impl.959(%N, %T.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.09be3b.2: %Int.as.EqWith.impl.NotEqual.type.12e310.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.8d4: <witness> = impl_witness imports.%EqWith.impl_witness_table.8be, @Int.as.EqWith.impl.959(%int_64, %ImplicitAs.facet.864) [concrete]
// CHECK:STDOUT:   %EqWith.facet.381: %EqWith.type.a25 = facet_value %i64, (%EqWith.impl_witness.8d4) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type.11e: type = fn_type @EqWith.WithSelf.NotEqual, @EqWith.WithSelf(Core.IntLiteral, %EqWith.facet.381) [concrete]
// CHECK:STDOUT:   %.f67: type = fn_type_with_self_type %EqWith.WithSelf.NotEqual.type.11e, %EqWith.facet.381 [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.type.ca8b6e.1: type = fn_type @Int.as.EqWith.impl.NotEqual.4, @Int.as.EqWith.impl.959(%int_64, %ImplicitAs.facet.864) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.d9f7af.1: %Int.as.EqWith.impl.NotEqual.type.ca8b6e.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.type.ca8b6e.2: type = fn_type @Int.as.EqWith.impl.NotEqual.3, @Int.as.EqWith.impl.959(%int_64, %ImplicitAs.facet.864) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.d9f7af.2: %Int.as.EqWith.impl.NotEqual.type.ca8b6e.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.specific_fn.6df0ce.1: <specific function> = specific_function %Int.as.EqWith.impl.NotEqual.d9f7af.2, @Int.as.EqWith.impl.NotEqual.3(%int_64, %ImplicitAs.facet.864) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.specific_fn.6df0ce.2: <specific function> = specific_function %Int.as.EqWith.impl.NotEqual.d9f7af.1, @Int.as.EqWith.impl.NotEqual.4(%int_64, %ImplicitAs.facet.864) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.196: <bound method> = bound_method %int_42.20e, %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e [concrete]
// CHECK:STDOUT:   %bound_method.6bc: <bound method> = bound_method %int_42.20e, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87 [concrete]
// CHECK:STDOUT:   %int_42.2ac: %i64 = int_value 42 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.98b: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %Opt.val.a68: %Opt.90b = struct_value (%int_0.97a, %uninit.96b) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.043: @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert.type (%From.as_type.as.ImplicitAs.impl.Convert.type.021) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @From.as_type.as.ImplicitAs.impl.%From.as_type.as.ImplicitAs.impl.Convert (constants.%From.as_type.as.ImplicitAs.impl.Convert.c43)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.883 = impl_witness_table (%Core.import_ref.043), @From.as_type.as.ImplicitAs.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.f5f: Core.IntLiteral = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%N (constants.%N)]
// CHECK:STDOUT:   %Core.import_ref.e37: @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt.type (%Int.as.AnyInt.impl.AsInt.type.9fe) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AnyInt.impl.%Int.as.AnyInt.impl.AsInt (constants.%Int.as.AnyInt.impl.AsInt.c51)]
// CHECK:STDOUT:   %AnyInt.impl_witness_table = impl_witness_table (%Core.import_ref.f5f, %Core.import_ref.e37), @Int.as.AnyInt.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.abd = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9009: %Core.IntLiteral.as.Negate.impl.Op.type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %Negate.impl_witness_table = impl_witness_table (%Core.import_ref.abd, %Core.import_ref.9009), @Core.IntLiteral.as.Negate.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.120 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.0cb: @Int.as.EqWith.impl.959.%Int.as.EqWith.impl.NotEqual.type.2 (%Int.as.EqWith.impl.NotEqual.type.12e310.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.959.%Int.as.EqWith.impl.NotEqual.2 (constants.%Int.as.EqWith.impl.NotEqual.09be3b.1)]
// CHECK:STDOUT:   %EqWith.impl_witness_table.8be = impl_witness_table (%Core.import_ref.120, %Core.import_ref.0cb), @Int.as.EqWith.impl.959 [concrete]
// CHECK:STDOUT:   %Core.NotEqual.7e1: @Int.as.EqWith.impl.959.%Int.as.EqWith.impl.NotEqual.type.1 (%Int.as.EqWith.impl.NotEqual.type.12e310.2) = import_ref Core//prelude/types/int, NotEqual, loaded [symbolic = @Int.as.EqWith.impl.959.%Int.as.EqWith.impl.NotEqual.1 (constants.%Int.as.EqWith.impl.NotEqual.09be3b.2)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %Opt.Some.decl: @Opt.%Opt.Some.type (%Opt.Some.type.949) = fn_decl @Opt.Some [symbolic = @Opt.%Opt.Some (constants.%Opt.Some.727)] {
// CHECK:STDOUT:     %_.param_patt.loc12_21.1: @Opt.Some.%pattern_type.loc12_21.1 (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %_.param_patt.loc12_21.2 (constants.%_.param_patt.79b)]
// CHECK:STDOUT:     %_.patt.loc12_21.1: @Opt.Some.%pattern_type.loc12_21.1 (%pattern_type.e6836e.1) = wrapper_binding_pattern _, %_.param_patt.loc12_21.1 [symbolic = %_.patt.loc12_21.2 (constants.%_.patt.2a8)]
// CHECK:STDOUT:     %return.param_patt.loc12_21.1: @Opt.Some.%pattern_type.loc12_21.2 (%pattern_type.491) = out_param_pattern [symbolic = %return.param_patt.loc12_21.2 (constants.%return.param_patt.baa)]
// CHECK:STDOUT:     %return.patt.loc12_21.1: @Opt.Some.%pattern_type.loc12_21.2 (%pattern_type.491) = return_slot_pattern %return.param_patt.loc12_21.1, %Opt.loc12_21.2 [symbolic = %return.patt.loc12_21.2 (constants.%return.patt.e19)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Opt.loc12_21.2: type = class_type @Opt, @Opt(constants.%T.d9f) [symbolic = %Opt.loc12_21.1 (constants.%Opt.bb7)]
// CHECK:STDOUT:     %.loc12_21.11: Core.Form = init_form %Opt.loc12_21.2 [symbolic = %.loc12_21.9 (constants.%.309)]
// CHECK:STDOUT:     %_.param: @Opt.Some.%T (%T.d9f) = value_param call_param0
// CHECK:STDOUT:     %_: @Opt.Some.%T (%T.d9f) = wrapper_binding _, %_.param
// CHECK:STDOUT:     %return.param: ref @Opt.Some.%Opt.loc12_21.1 (%Opt.bb7) = out_param call_param1
// CHECK:STDOUT:     %return: ref @Opt.Some.%Opt.loc12_21.1 (%Opt.bb7) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Opt.decl: %Opt.type = class_decl @Opt [concrete = constants.%Opt.generic] {
// CHECK:STDOUT:     %T.patt.loc12_13.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc12_13.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc12_15.1: type = splice_block %.loc12_15.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc12_15.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc12_13.2: type = symbolic_binding T, 0 [symbolic = %T.loc12_13.1 (constants.%T.d9f)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Widen.decl: %Widen.type = fn_decl @Widen [concrete = constants.%Widen] {
// CHECK:STDOUT:     %o.param_patt: %pattern_type.52f = value_param_pattern [concrete = constants.%o.param_patt]
// CHECK:STDOUT:     %o.patt: %pattern_type.52f = wrapper_binding_pattern o, %o.param_patt [concrete = constants.%o.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.c0e = out_param_pattern [concrete = constants.%return.param_patt.e00]
// CHECK:STDOUT:     %return.patt: %pattern_type.c0e = return_slot_pattern %return.param_patt, %i64.loc17 [concrete = constants.%return.patt.e8c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i64.loc17: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %.loc17_26: Core.Form = init_form %i64.loc17 [concrete = constants.%.baa]
// CHECK:STDOUT:     %o.param: %Opt.90b = value_param call_param0
// CHECK:STDOUT:     %.loc17_20: type = splice_block %Opt [concrete = constants.%Opt.90b] {
// CHECK:STDOUT:       %Opt.ref: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:       %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %Opt: type = class_type @Opt, @Opt(constants.%i32) [concrete = constants.%Opt.90b]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %o: %Opt.90b = wrapper_binding o, %o.param
// CHECK:STDOUT:     %return.param: ref %i64 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i64 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Run.decl: %Run.type = fn_decl @Run [concrete = constants.%Run] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc26 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc26: Core.Form = init_form %i32.loc26 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @Opt(%T.loc12_13.2: type) {
// CHECK:STDOUT:   %T.patt.loc12_13.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc12_13.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc12_13.1: type = symbolic_binding T, 0 [symbolic = %T.loc12_13.1 (constants.%T.d9f)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc12_13.1 [symbolic = %pattern_type (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %value.param_patt: @Opt.%pattern_type (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %value.param_patt (constants.%value.param_patt.6cd)]
// CHECK:STDOUT:   %value.patt: @Opt.%pattern_type (%pattern_type.e6836e.1) = wrapper_binding_pattern value, %value.param_patt [symbolic = %value.patt (constants.%value.patt.79a)]
// CHECK:STDOUT:   %require_complete.loc13: <witness> = require_complete_type %T.loc12_13.1 [symbolic = %require_complete.loc13 (constants.%require_complete.4b70cb.1)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T.loc12_13.1) [symbolic = %tuple.type (constants.%tuple.type.54b)]
// CHECK:STDOUT:   %.loc15_1.14: type = custom_layout_type {size=0, align=0, .Some@0: @Opt.%tuple.type (%tuple.type.54b)} [symbolic = %.loc15_1.14 (constants.%.43d)]
// CHECK:STDOUT:   %struct_type.discriminant.payload: type = struct_type {.discriminant: %u1, .payload: @Opt.%.loc15_1.14 (%.43d)} [symbolic = %struct_type.discriminant.payload (constants.%struct_type.discriminant.payload.099)]
// CHECK:STDOUT:   %complete_type.loc15_1.2: <witness> = complete_type_witness %struct_type.discriminant.payload [symbolic = %complete_type.loc15_1.2 (constants.%complete_type.d0d)]
// CHECK:STDOUT:   %Opt.Some.type: type = fn_type @Opt.Some, @Opt(%T.loc12_13.1) [symbolic = %Opt.Some.type (constants.%Opt.Some.type.949)]
// CHECK:STDOUT:   %Opt.Some: @Opt.%Opt.Some.type (%Opt.Some.type.949) = struct_value () [symbolic = %Opt.Some (constants.%Opt.Some.727)]
// CHECK:STDOUT:   %Opt: type = class_type @Opt, @Opt(%T.loc12_13.1) [symbolic = %Opt (constants.%Opt.bb7)]
// CHECK:STDOUT:   %require_complete.loc15: <witness> = require_complete_type %Opt [symbolic = %require_complete.loc15 (constants.%require_complete.d15)]
// CHECK:STDOUT:   %uninit.loc15_1.2: @Opt.%.loc15_1.14 (%.43d) = uninitialized_value [symbolic = %uninit.loc15_1.2 (constants.%uninit.548)]
// CHECK:STDOUT:   %Opt.val: @Opt.%Opt (%Opt.bb7) = struct_value (constants.%int_1.5c2, %uninit.loc15_1.2) [symbolic = %Opt.val (constants.%Opt.val.c6a)]
// CHECK:STDOUT:   %.loc15_1.15: ref @Opt.%Opt (%Opt.bb7) = temporary invalid, %Opt.val [symbolic = %.loc15_1.15 (constants.%.c88)]
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     %value.param: @Opt.%T.loc12_13.1 (%T.d9f) = value_param call_param0
// CHECK:STDOUT:     %T.ref: type = name_ref T, %T.loc12_13.2 [symbolic = %T.loc12_13.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %value: @Opt.%T.loc12_13.1 (%T.d9f) = wrapper_binding value, %value.param
// CHECK:STDOUT:     %.loc15_1.1: type = custom_layout_type {size=0, align=0, .Some@0: %tuple.type.54b} [symbolic = %.loc15_1.14 (constants.%.43d)]
// CHECK:STDOUT:     %complete_type.loc15_1.1: <witness> = complete_type_witness constants.%struct_type.discriminant.payload.099 [symbolic = %complete_type.loc15_1.2 (constants.%complete_type.d0d)]
// CHECK:STDOUT:     %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem0.loc15_1.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:     %bound_method.loc15_1.1: <bound method> = bound_method %int_1, %impl.elem0.loc15_1.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:     %specific_fn.loc15_1.1: <specific function> = specific_function %impl.elem0.loc15_1.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:     %bound_method.loc15_1.2: <bound method> = bound_method %int_1, %specific_fn.loc15_1.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc15_1.2(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc15_1.2: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc15_1.3: %u1 = converted %int_1, %.loc15_1.2 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc15_1.4: %struct_type.discriminant = struct_literal (%.loc15_1.3) [concrete = constants.%struct]
// CHECK:STDOUT:     %impl.elem0.loc15_1.2: %.b74 = impl_witness_access constants.%Copy.impl_witness.dff, element0 [concrete = constants.%UInt.as.Copy.impl.Op.028]
// CHECK:STDOUT:     %bound_method.loc15_1.3: <bound method> = bound_method %.loc15_1.3, %impl.elem0.loc15_1.2 [concrete = constants.%UInt.as.Copy.impl.Op.bound]
// CHECK:STDOUT:     %specific_fn.loc15_1.2: <specific function> = specific_function %impl.elem0.loc15_1.2, @UInt.as.Copy.impl.Op(constants.%int_1.5b8) [concrete = constants.%UInt.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc15_1.4: <bound method> = bound_method %.loc15_1.3, %specific_fn.loc15_1.2 [concrete = constants.%bound_method.357]
// CHECK:STDOUT:     %UInt.as.Copy.impl.Op.call: init %u1 = call %bound_method.loc15_1.4(%.loc15_1.3) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc15_1.5: ref @Opt.%Opt (%Opt.bb7) = temporary_storage
// CHECK:STDOUT:     %.loc15_1.6: ref %u1 = class_element_access %.loc15_1.5, element0
// CHECK:STDOUT:     %.loc15_1.7: init %u1 to %.loc15_1.6 = in_place_init %UInt.as.Copy.impl.Op.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc15_1.8: ref @Opt.%.loc15_1.14 (%.43d) = class_element_access %.loc15_1.5, element1
// CHECK:STDOUT:     %uninit.loc15_1.1: @Opt.%.loc15_1.14 (%.43d) = uninitialized_value [symbolic = %uninit.loc15_1.2 (constants.%uninit.548)]
// CHECK:STDOUT:     %.loc15_1.9: init @Opt.%.loc15_1.14 (%.43d) to %.loc15_1.8 = in_place_init %uninit.loc15_1.1 [symbolic = %uninit.loc15_1.2 (constants.%uninit.548)]
// CHECK:STDOUT:     %.loc15_1.10: init @Opt.%Opt (%Opt.bb7) to %.loc15_1.5 = class_init (%.loc15_1.7, %.loc15_1.9) [symbolic = %Opt.val (constants.%Opt.val.c6a)]
// CHECK:STDOUT:     %.loc15_1.11: init @Opt.%Opt (%Opt.bb7) = converted %.loc15_1.4, %.loc15_1.10 [symbolic = %Opt.val (constants.%Opt.val.c6a)]
// CHECK:STDOUT:     %.loc15_1.12: ref @Opt.%Opt (%Opt.bb7) = temporary %.loc15_1.5, %.loc15_1.11 [symbolic = %.loc15_1.15 (constants.%.c88)]
// CHECK:STDOUT:     %.loc15_1.13: @Opt.%Opt (%Opt.bb7) = acquire_value %.loc15_1.12 [symbolic = %Opt.val (constants.%Opt.val.c6a)]
// CHECK:STDOUT:     %None: @Opt.%Opt (%Opt.bb7) = alias_binding None, %.loc15_1.13 [symbolic = %Opt.val (constants.%Opt.val.c6a)]
// CHECK:STDOUT:     complete_type_witness = %complete_type.loc15_1.1
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%Opt.bb7
// CHECK:STDOUT:     .T = <poisoned>
// CHECK:STDOUT:     .Some = generated.%Opt.Some.decl
// CHECK:STDOUT:     .None = %None
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Opt.Some(@Opt.%T.loc12_13.2: type) {
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0 [symbolic = %T (constants.%T.d9f)]
// CHECK:STDOUT:   %pattern_type.loc12_21.1: type = pattern_type %T [symbolic = %pattern_type.loc12_21.1 (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %_.param_patt.loc12_21.2: @Opt.Some.%pattern_type.loc12_21.1 (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %_.param_patt.loc12_21.2 (constants.%_.param_patt.79b)]
// CHECK:STDOUT:   %_.patt.loc12_21.2: @Opt.Some.%pattern_type.loc12_21.1 (%pattern_type.e6836e.1) = wrapper_binding_pattern _, %_.param_patt.loc12_21.2 [symbolic = %_.patt.loc12_21.2 (constants.%_.patt.2a8)]
// CHECK:STDOUT:   %Opt.loc12_21.1: type = class_type @Opt, @Opt(%T) [symbolic = %Opt.loc12_21.1 (constants.%Opt.bb7)]
// CHECK:STDOUT:   %.loc12_21.9: Core.Form = init_form %Opt.loc12_21.1 [symbolic = %.loc12_21.9 (constants.%.309)]
// CHECK:STDOUT:   %pattern_type.loc12_21.2: type = pattern_type %Opt.loc12_21.1 [symbolic = %pattern_type.loc12_21.2 (constants.%pattern_type.491)]
// CHECK:STDOUT:   %return.param_patt.loc12_21.2: @Opt.Some.%pattern_type.loc12_21.2 (%pattern_type.491) = out_param_pattern [symbolic = %return.param_patt.loc12_21.2 (constants.%return.param_patt.baa)]
// CHECK:STDOUT:   %return.patt.loc12_21.2: @Opt.Some.%pattern_type.loc12_21.2 (%pattern_type.491) = return_slot_pattern %return.param_patt.loc12_21.2, %Opt.loc12_21.1 [symbolic = %return.patt.loc12_21.2 (constants.%return.patt.e19)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc12_21.1: <witness> = require_complete_type %T [symbolic = %require_complete.loc12_21.1 (constants.%require_complete.4b70cb.1)]
// CHECK:STDOUT:   %require_complete.loc12_21.2: <witness> = require_complete_type %Opt.loc12_21.1 [symbolic = %require_complete.loc12_21.2 (constants.%require_complete.d15)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T) [symbolic = %tuple.type (constants.%tuple.type.54b)]
// CHECK:STDOUT:   %.loc12_21.10: type = custom_layout_type {size=0, align=0, .Some@0: @Opt.Some.%tuple.type (%tuple.type.54b)} [symbolic = %.loc12_21.10 (constants.%.43d)]
// CHECK:STDOUT:   %uninit.loc12_21.2: @Opt.Some.%.loc12_21.10 (%.43d) = uninitialized_value [symbolic = %uninit.loc12_21.2 (constants.%uninit.548)]
// CHECK:STDOUT:   %Opt.val: @Opt.Some.%Opt.loc12_21.1 (%Opt.bb7) = struct_value (constants.%int_0.97a, %uninit.loc12_21.2) [symbolic = %Opt.val (constants.%Opt.val.cc8)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%_.param: @Opt.Some.%T (%T.d9f)) -> out %return.param: @Opt.Some.%Opt.loc12_21.1 (%Opt.bb7) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %.loc12_21.1: ref %u1 = class_element_access %return.param, element0
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:     %bound_method.loc12_21.1: <bound method> = bound_method %int_0, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:     %bound_method.loc12_21.2: <bound method> = bound_method %int_0, %specific_fn [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc12_21.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc12_21.2: init %u1 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc12_21.3: init %u1 to %.loc12_21.1 = in_place_init %.loc12_21.2 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc12_21.4: ref @Opt.Some.%.loc12_21.10 (%.43d) = class_element_access %return.param, element1
// CHECK:STDOUT:     %.loc12_21.5: ref @Opt.Some.%tuple.type (%tuple.type.54b) = class_element_access %.loc12_21.4, element0
// CHECK:STDOUT:     %.loc13_17.1: init @Opt.Some.%tuple.type (%tuple.type.54b) to %.loc12_21.5 = tuple_init (%_.param)
// CHECK:STDOUT:     %uninit.loc12_21.1: @Opt.Some.%.loc12_21.10 (%.43d) = uninitialized_value [symbolic = %uninit.loc12_21.2 (constants.%uninit.548)]
// CHECK:STDOUT:     %.loc12_21.6: init @Opt.Some.%.loc12_21.10 (%.43d) to %.loc12_21.4 = in_place_init %uninit.loc12_21.1 [symbolic = %uninit.loc12_21.2 (constants.%uninit.548)]
// CHECK:STDOUT:     %.loc12_21.7: init @Opt.Some.%Opt.loc12_21.1 (%Opt.bb7) to %return.param = class_init (%.loc12_21.3, %.loc12_21.6) [symbolic = %Opt.val (constants.%Opt.val.cc8)]
// CHECK:STDOUT:     %.loc12_21.8: init @Opt.Some.%Opt.loc12_21.1 (%Opt.bb7) = update_init %.loc12_21.7, %.loc13_17.1
// CHECK:STDOUT:     %tuple.elem0: ref @Opt.Some.%T (%T.d9f) = tuple_access %.loc12_21.5, element0
// CHECK:STDOUT:     %.loc13_17.2: init @Opt.Some.%T (%T.d9f) to %tuple.elem0 = in_place_init %_.param
// CHECK:STDOUT:     return %.loc12_21.8 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Widen(%o.param: %Opt.90b) -> out %return.param: %i64 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %o.ref: %Opt.90b = name_ref o, %o
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %v.patt: %pattern_type.c0e = value_binding_pattern v [concrete = constants.%v.patt]
// CHECK:STDOUT:     %.loc19_17.1: %pattern_type.a0f = tuple_pattern (%v.patt) [concrete = constants.%.f05]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc19_24.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc19_24.1: <bound method> = bound_method %int_0, %impl.elem0.loc19_24.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:   %specific_fn.loc19_24.1: <specific function> = specific_function %impl.elem0.loc19_24.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc19_24.2: <bound method> = bound_method %int_0, %specific_fn.loc19_24.1 [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19: init %u1 = call %bound_method.loc19_24.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc19_24.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc19_24.2: %u1 = converted %int_0, %.loc19_24.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc19_24.3: ref %u1 = class_element_access %o.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc19_24.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc19_24.3: <bound method> = bound_method %.loc19_24.2, %impl.elem0.loc19_24.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.fd1]
// CHECK:STDOUT:   %specific_fn.loc19_24.2: <specific function> = specific_function %impl.elem0.loc19_24.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc19_24.4: <bound method> = bound_method %.loc19_24.2, %specific_fn.loc19_24.2 [concrete = constants.%bound_method.c5d]
// CHECK:STDOUT:   %.loc19_24.4: %u1 = acquire_value %.loc19_24.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc19: init bool = call %bound_method.loc19_24.4(%.loc19_24.2, %.loc19_24.4)
// CHECK:STDOUT:   %.loc19_24.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc19
// CHECK:STDOUT:   %.loc19_24.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc19, %.loc19_24.5
// CHECK:STDOUT:   if %.loc19_24.6 br !match.case.then.loc19 else br !match.case.else.loc19
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc19:
// CHECK:STDOUT:   %.loc19_24.7: ref %.ece = class_element_access %o.ref, element1
// CHECK:STDOUT:   %.loc19_24.8: ref %tuple.type.294 = class_element_access %.loc19_24.7, element0
// CHECK:STDOUT:   %tuple.elem0.loc19_24.1: ref %i32 = tuple_access %.loc19_24.8, element0
// CHECK:STDOUT:   %impl.elem0.loc19_24.3: %.bad = impl_witness_access constants.%ImplicitAs.impl_witness.97b, element0 [concrete = constants.%From.as_type.as.ImplicitAs.impl.Convert.091]
// CHECK:STDOUT:   %bound_method.loc19_24.5: <bound method> = bound_method %tuple.elem0.loc19_24.1, %impl.elem0.loc19_24.3
// CHECK:STDOUT:   %specific_fn.loc19_24.3: <specific function> = specific_function %impl.elem0.loc19_24.3, @From.as_type.as.ImplicitAs.impl.Convert(constants.%int_64, constants.%facet_value) [concrete = constants.%From.as_type.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc19_24.6: <bound method> = bound_method %tuple.elem0.loc19_24.1, %specific_fn.loc19_24.3
// CHECK:STDOUT:   %.loc19_24.9: %i32 = acquire_value %tuple.elem0.loc19_24.1
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.call: init %i64 = call %bound_method.loc19_24.6(%.loc19_24.9)
// CHECK:STDOUT:   %.loc19_24.10: %i64 = value_of_initializer %From.as_type.as.ImplicitAs.impl.Convert.call
// CHECK:STDOUT:   %.loc19_24.11: %i64 = converted %tuple.elem0.loc19_24.1, %.loc19_24.10
// CHECK:STDOUT:   %tuple: %tuple.type.27c = tuple_value (%.loc19_24.11)
// CHECK:STDOUT:   %.loc19_17.2: %tuple.type.27c = converted %.loc19_24.8, %tuple
// CHECK:STDOUT:   %tuple.elem0.loc19_24.2: %i64 = tuple_access %.loc19_17.2, element0
// CHECK:STDOUT:   %i64.loc19: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %v: %i64 = wrapper_binding v, %tuple.elem0.loc19_24.2
// CHECK:STDOUT:   %v.ref: %i64 = name_ref v, %v
// CHECK:STDOUT:   %impl.elem0.loc19_36: %.85d = impl_witness_access constants.%Copy.impl_witness.705, element0 [concrete = constants.%Int.as.Copy.impl.Op.7f0]
// CHECK:STDOUT:   %bound_method.loc19_36.1: <bound method> = bound_method %v.ref, %impl.elem0.loc19_36
// CHECK:STDOUT:   %specific_fn.loc19_36: <specific function> = specific_function %impl.elem0.loc19_36, @Int.as.Copy.impl.Op(constants.%int_64) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn.a7e]
// CHECK:STDOUT:   %bound_method.loc19_36.2: <bound method> = bound_method %v.ref, %specific_fn.loc19_36
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i64 = call %bound_method.loc19_36.2(%v.ref)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc19:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.52f = expr_pattern %None.ref [concrete] in {
// CHECK:STDOUT:       %.loc20_10.2: %Opt.90b = specific_constant @Opt.%None, @Opt(constants.%i32) [concrete = constants.%Opt.val.306]
// CHECK:STDOUT:       %None.ref: %Opt.90b = name_ref None, %.loc20_10.2 [concrete = constants.%Opt.val.306]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc20_10.1: %Opt.90b = splice_block %None.ref [concrete = constants.%Opt.val.306] {
// CHECK:STDOUT:     %.loc20_10.2: %Opt.90b = specific_constant @Opt.%None, @Opt(constants.%i32) [concrete = constants.%Opt.val.306]
// CHECK:STDOUT:     %None.ref: %Opt.90b = name_ref None, %.loc20_10.2 [concrete = constants.%Opt.val.306]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_1.loc20_16: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc20_16.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc20_16.1: <bound method> = bound_method %int_1.loc20_16, %impl.elem0.loc20_16.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc20_16.1: <specific function> = specific_function %impl.elem0.loc20_16.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc20_16.2: <bound method> = bound_method %int_1.loc20_16, %specific_fn.loc20_16.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20_16: init %u1 = call %bound_method.loc20_16.2(%int_1.loc20_16) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc20_16.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20_16 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc20_16.2: %u1 = converted %int_1.loc20_16, %.loc20_16.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc20_16.3: ref %u1 = class_element_access %o.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc20_16.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc20_16.3: <bound method> = bound_method %.loc20_16.2, %impl.elem0.loc20_16.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:   %specific_fn.loc20_16.2: <specific function> = specific_function %impl.elem0.loc20_16.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc20_16.4: <bound method> = bound_method %.loc20_16.2, %specific_fn.loc20_16.2 [concrete = constants.%bound_method.6e8]
// CHECK:STDOUT:   %.loc20_16.4: %u1 = acquire_value %.loc20_16.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc20: init bool = call %bound_method.loc20_16.4(%.loc20_16.2, %.loc20_16.4)
// CHECK:STDOUT:   %.loc20_16.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc20
// CHECK:STDOUT:   %.loc20_16.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc20, %.loc20_16.5
// CHECK:STDOUT:   if %.loc20_16.6 br !match.case.then.loc20 else br !match.case.else.loc20
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc20:
// CHECK:STDOUT:   %int_1.loc20_29: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1.loc20: %.325 = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %bound_method.loc20_28: <bound method> = bound_method %int_1.loc20_29, %impl.elem1.loc20 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound.619]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.call.loc20: init Core.IntLiteral = call %bound_method.loc20_28(%int_1.loc20_29) [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %impl.elem0.loc20_30: %.b6d = impl_witness_access constants.%ImplicitAs.impl_witness.352, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.44e]
// CHECK:STDOUT:   %bound_method.loc20_30.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call.loc20, %impl.elem0.loc20_30 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.225]
// CHECK:STDOUT:   %specific_fn.loc20_30: <specific function> = specific_function %impl.elem0.loc20_30, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87]
// CHECK:STDOUT:   %bound_method.loc20_30.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call.loc20, %specific_fn.loc20_30 [concrete = constants.%bound_method.671]
// CHECK:STDOUT:   %.loc20_28.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call.loc20 [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %.loc20_28.2: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call.loc20, %.loc20_28.1 [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20_30: init %i64 = call %bound_method.loc20_30.2(%.loc20_28.2) [concrete = constants.%int_-1.eb4]
// CHECK:STDOUT:   %.loc20_30: init %i64 = converted %Core.IntLiteral.as.Negate.impl.Op.call.loc20, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20_30 [concrete = constants.%int_-1.eb4]
// CHECK:STDOUT:   return %.loc20_30
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc20:
// CHECK:STDOUT:   br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT: !match.done:
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %impl.elem1.loc23: %.325 = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %bound_method.loc23_10: <bound method> = bound_method %int_2, %impl.elem1.loc23 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound.97e]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.call.loc23: init Core.IntLiteral = call %bound_method.loc23_10(%int_2) [concrete = constants.%int_-2.962]
// CHECK:STDOUT:   %impl.elem0.loc23: %.b6d = impl_witness_access constants.%ImplicitAs.impl_witness.352, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.44e]
// CHECK:STDOUT:   %bound_method.loc23_12.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call.loc23, %impl.elem0.loc23 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.dea]
// CHECK:STDOUT:   %specific_fn.loc23: <specific function> = specific_function %impl.elem0.loc23, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87]
// CHECK:STDOUT:   %bound_method.loc23_12.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call.loc23, %specific_fn.loc23 [concrete = constants.%bound_method.fac]
// CHECK:STDOUT:   %.loc23_10.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call.loc23 [concrete = constants.%int_-2.962]
// CHECK:STDOUT:   %.loc23_10.2: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call.loc23, %.loc23_10.1 [concrete = constants.%int_-2.962]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23: init %i64 = call %bound_method.loc23_12.2(%.loc23_10.2) [concrete = constants.%int_-2.912]
// CHECK:STDOUT:   %.loc23_12: init %i64 = converted %Core.IntLiteral.as.Negate.impl.Op.call.loc23, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23 [concrete = constants.%int_-2.912]
// CHECK:STDOUT:   return %.loc23_12
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Opt.ref.loc27_21: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:   %i32.loc27_25: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Opt.loc27_28: type = class_type @Opt, @Opt(constants.%i32) [concrete = constants.%Opt.90b]
// CHECK:STDOUT:   %.loc27_29: %Opt.Some.type.dcb = specific_constant generated.%Opt.Some.decl, @Opt(constants.%i32) [concrete = constants.%Opt.Some.639]
// CHECK:STDOUT:   %Some.ref: %Opt.Some.type.dcb = name_ref Some, %.loc27_29 [concrete = constants.%Opt.Some.639]
// CHECK:STDOUT:   %int_42.loc27: Core.IntLiteral = int_value 42 [concrete = constants.%int_42.20e]
// CHECK:STDOUT:   %Opt.Some.specific_fn: <specific function> = specific_function %Some.ref, @Opt.Some(constants.%i32) [concrete = constants.%Opt.Some.specific_fn]
// CHECK:STDOUT:   %.loc27_37.1: ref %Opt.90b = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc27: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc27_35.1: <bound method> = bound_method %int_42.loc27, %impl.elem0.loc27 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8da]
// CHECK:STDOUT:   %specific_fn.loc27: <specific function> = specific_function %impl.elem0.loc27, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc27_35.2: <bound method> = bound_method %int_42.loc27, %specific_fn.loc27 [concrete = constants.%bound_method.741]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc27: init %i32 = call %bound_method.loc27_35.2(%int_42.loc27) [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %.loc27_35.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc27 [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %.loc27_35.2: %i32 = converted %int_42.loc27, %.loc27_35.1 [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %Opt.Some.call: init %Opt.90b to %.loc27_37.1 = call %Opt.Some.specific_fn(%.loc27_35.2)
// CHECK:STDOUT:   %.loc27_37.2: ref %Opt.90b = temporary %.loc27_37.1, %Opt.Some.call
// CHECK:STDOUT:   %.loc27_37.3: %Opt.90b = acquire_value %.loc27_37.2
// CHECK:STDOUT:   %.loc27_17: type = splice_block %Opt.loc27_17 [concrete = constants.%Opt.90b] {
// CHECK:STDOUT:     %Opt.ref.loc27_10: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:     %i32.loc27_14: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %Opt.loc27_17: type = class_type @Opt, @Opt(constants.%i32) [concrete = constants.%Opt.90b]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %s: %Opt.90b = wrapper_binding s, %.loc27_37.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %s.patt: %pattern_type.52f = value_binding_pattern s [concrete = constants.%s.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Widen.ref: %Widen.type = name_ref Widen, file.%Widen.decl [concrete = constants.%Widen]
// CHECK:STDOUT:   %s.ref: %Opt.90b = name_ref s, %s
// CHECK:STDOUT:   %Widen.call: init %i64 = call %Widen.ref(%s.ref)
// CHECK:STDOUT:   %int_42.loc28: Core.IntLiteral = int_value 42 [concrete = constants.%int_42.20e]
// CHECK:STDOUT:   %impl.elem1: %.f67 = impl_witness_access constants.%EqWith.impl_witness.8d4, element1 [concrete = constants.%Int.as.EqWith.impl.NotEqual.d9f7af.2]
// CHECK:STDOUT:   %bound_method.loc28_16.1: <bound method> = bound_method %Widen.call, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc28_16: <specific function> = specific_function %impl.elem1, @Int.as.EqWith.impl.NotEqual.3(constants.%int_64, constants.%ImplicitAs.facet.864) [concrete = constants.%Int.as.EqWith.impl.NotEqual.specific_fn.6df0ce.1]
// CHECK:STDOUT:   %bound_method.loc28_16.2: <bound method> = bound_method %Widen.call, %specific_fn.loc28_16
// CHECK:STDOUT:   %.loc28_14.1: %i64 = value_of_initializer %Widen.call
// CHECK:STDOUT:   %.loc28_14.2: %i64 = converted %Widen.call, %.loc28_14.1
// CHECK:STDOUT:   %.loc28_16: %Int.as.EqWith.impl.NotEqual.type.ca8b6e.1 = specific_constant imports.%Core.NotEqual.7e1, @Int.as.EqWith.impl.959(constants.%int_64, constants.%ImplicitAs.facet.864) [concrete = constants.%Int.as.EqWith.impl.NotEqual.d9f7af.1]
// CHECK:STDOUT:   %NotEqual.ref: %Int.as.EqWith.impl.NotEqual.type.ca8b6e.1 = name_ref NotEqual, %.loc28_16 [concrete = constants.%Int.as.EqWith.impl.NotEqual.d9f7af.1]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.bound: <bound method> = bound_method %.loc28_14.2, %NotEqual.ref
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.specific_fn: <specific function> = specific_function %NotEqual.ref, @Int.as.EqWith.impl.NotEqual.4(constants.%int_64, constants.%ImplicitAs.facet.864) [concrete = constants.%Int.as.EqWith.impl.NotEqual.specific_fn.6df0ce.2]
// CHECK:STDOUT:   %bound_method.loc28_16.3: <bound method> = bound_method %.loc28_14.2, %Int.as.EqWith.impl.NotEqual.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc28: %.b6d = impl_witness_access constants.%ImplicitAs.impl_witness.352, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.44e]
// CHECK:STDOUT:   %bound_method.loc28_19.1: <bound method> = bound_method %int_42.loc28, %impl.elem0.loc28 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.196]
// CHECK:STDOUT:   %specific_fn.loc28_19: <specific function> = specific_function %impl.elem0.loc28, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87]
// CHECK:STDOUT:   %bound_method.loc28_19.2: <bound method> = bound_method %int_42.loc28, %specific_fn.loc28_19 [concrete = constants.%bound_method.6bc]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc28: init %i64 = call %bound_method.loc28_19.2(%int_42.loc28) [concrete = constants.%int_42.2ac]
// CHECK:STDOUT:   %.loc28_19.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc28 [concrete = constants.%int_42.2ac]
// CHECK:STDOUT:   %.loc28_19.2: %i64 = converted %int_42.loc28, %.loc28_19.1 [concrete = constants.%int_42.2ac]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.call: init bool = call %bound_method.loc28_16.3(%.loc28_14.2, %.loc28_19.2)
// CHECK:STDOUT:   %.loc28_21.1: bool = value_of_initializer %Int.as.EqWith.impl.NotEqual.call
// CHECK:STDOUT:   %.loc28_21.2: bool = converted %Int.as.EqWith.impl.NotEqual.call, %.loc28_21.1
// CHECK:STDOUT:   if %.loc28_21.2 br !if.then else br !if.else
// CHECK:STDOUT:
// CHECK:STDOUT: !if.then:
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc29: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc29_13.1: <bound method> = bound_method %int_1, %impl.elem0.loc29 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc29: <specific function> = specific_function %impl.elem0.loc29, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc29_13.2: <bound method> = bound_method %int_1, %specific_fn.loc29 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc29: init %i32 = call %bound_method.loc29_13.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc29: init %i32 = converted %int_1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc29 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   return %.loc29
// CHECK:STDOUT:
// CHECK:STDOUT: !if.else:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc31: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc31_11.1: <bound method> = bound_method %int_0, %impl.elem0.loc31 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc31: <specific function> = specific_function %impl.elem0.loc31, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc31_11.2: <bound method> = bound_method %int_0, %specific_fn.loc31 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc31: init %i32 = call %bound_method.loc31_11.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc31: init %i32 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc31 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc31
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_37.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_37.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_37.3(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_37.4(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_37.5(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_37.6(%self.param: ref %.ece) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_37.7(%self.param: ref %struct_type.discriminant.payload.023) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_37.8(%self.param: ref %Opt.90b) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Opt(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc12_13.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc12_13.1 => constants.%T.d9f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Opt.Some(constants.%T.d9f) {
// CHECK:STDOUT:   %T => constants.%T.d9f
// CHECK:STDOUT:   %pattern_type.loc12_21.1 => constants.%pattern_type.e6836e.1
// CHECK:STDOUT:   %_.param_patt.loc12_21.2 => constants.%_.param_patt.79b
// CHECK:STDOUT:   %_.patt.loc12_21.2 => constants.%_.patt.2a8
// CHECK:STDOUT:   %Opt.loc12_21.1 => constants.%Opt.bb7
// CHECK:STDOUT:   %.loc12_21.9 => constants.%.309
// CHECK:STDOUT:   %pattern_type.loc12_21.2 => constants.%pattern_type.491
// CHECK:STDOUT:   %return.param_patt.loc12_21.2 => constants.%return.param_patt.baa
// CHECK:STDOUT:   %return.patt.loc12_21.2 => constants.%return.patt.e19
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Opt(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc12_13.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc12_13.1 => constants.%i32
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %value.param_patt => constants.%value.param_patt.2ad
// CHECK:STDOUT:   %value.patt => constants.%value.patt.f70
// CHECK:STDOUT:   %require_complete.loc13 => constants.%complete_type.f8a
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.294
// CHECK:STDOUT:   %.loc15_1.14 => constants.%.ece
// CHECK:STDOUT:   %struct_type.discriminant.payload => constants.%struct_type.discriminant.payload.023
// CHECK:STDOUT:   %complete_type.loc15_1.2 => constants.%complete_type.fa8
// CHECK:STDOUT:   %Opt.Some.type => constants.%Opt.Some.type.dcb
// CHECK:STDOUT:   %Opt.Some => constants.%Opt.Some.639
// CHECK:STDOUT:   %Opt => constants.%Opt.90b
// CHECK:STDOUT:   %require_complete.loc15 => constants.%complete_type.fa8
// CHECK:STDOUT:   %uninit.loc15_1.2 => constants.%uninit.96b
// CHECK:STDOUT:   %Opt.val => constants.%Opt.val.306
// CHECK:STDOUT:   %.loc15_1.15 => constants.%.faa
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Opt.Some(constants.%i32) {
// CHECK:STDOUT:   %T => constants.%i32
// CHECK:STDOUT:   %pattern_type.loc12_21.1 => constants.%pattern_type.d94
// CHECK:STDOUT:   %_.param_patt.loc12_21.2 => constants.%_.param_patt.477
// CHECK:STDOUT:   %_.patt.loc12_21.2 => constants.%_.patt.493
// CHECK:STDOUT:   %Opt.loc12_21.1 => constants.%Opt.90b
// CHECK:STDOUT:   %.loc12_21.9 => constants.%.26f
// CHECK:STDOUT:   %pattern_type.loc12_21.2 => constants.%pattern_type.52f
// CHECK:STDOUT:   %return.param_patt.loc12_21.2 => constants.%return.param_patt.b9f
// CHECK:STDOUT:   %return.patt.loc12_21.2 => constants.%return.patt.d30
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc12_21.1 => constants.%complete_type.f8a
// CHECK:STDOUT:   %require_complete.loc12_21.2 => constants.%complete_type.fa8
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.294
// CHECK:STDOUT:   %.loc12_21.10 => constants.%.ece
// CHECK:STDOUT:   %uninit.loc12_21.2 => constants.%uninit.96b
// CHECK:STDOUT:   %Opt.val => constants.%Opt.val.a68
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- use_imported.carbon = $use_imported
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %P.type: type = parameterized_class_name_type @P [concrete]
// CHECK:STDOUT:   %P.generic: %P.type = struct_value () [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %tuple.type.39d: type = tuple_type (%T.d9f, %T.d9f) [symbolic]
// CHECK:STDOUT:   %.9275: type = custom_layout_type {size=0, align=0, .Both@0: %tuple.type.39d} [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %P.e16: type = class_type @P, @P(%T.d9f) [symbolic]
// CHECK:STDOUT:   %uninit.01b: %.9275 = uninitialized_value [symbolic]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %P.val.a00: %P.e16 = struct_value (%int_1.5c2, %uninit.01b) [symbolic]
// CHECK:STDOUT:   %P.Both.type.835: type = fn_type @P.Both, @P(%T.d9f) [symbolic]
// CHECK:STDOUT:   %P.Both.e3c: %P.Both.type.835 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %P.6d4: type = class_type @P, @P(%i32) [concrete]
// CHECK:STDOUT:   %pattern_type.94f: type = pattern_type %P.6d4 [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.94f = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.94f = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Sum.type: type = fn_type @Sum [concrete]
// CHECK:STDOUT:   %Sum: %Sum.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %tuple.type.35f: type = tuple_type (%i32, %i32) [concrete]
// CHECK:STDOUT:   %.434: type = custom_layout_type {size=8, align=4, .Both@0: %tuple.type.35f} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.6f3: type = struct_type {.discriminant: %u1, .payload: %.434} [concrete]
// CHECK:STDOUT:   %P.Both.type.a84: type = fn_type @P.Both, @P(%i32) [concrete]
// CHECK:STDOUT:   %P.Both.c61: %P.Both.type.a84 = struct_value () [concrete]
// CHECK:STDOUT:   %uninit.e1a: %.434 = uninitialized_value [concrete]
// CHECK:STDOUT:   %P.val.37c: %P.6d4 = struct_value (%int_1.5c2, %uninit.e1a) [concrete]
// CHECK:STDOUT:   %x.patt.16f: %pattern_type.d94 = value_binding_pattern x [concrete]
// CHECK:STDOUT:   %y.patt.ac0: %pattern_type.d94 = value_binding_pattern y [concrete]
// CHECK:STDOUT:   %pattern_type.354: type = pattern_type %tuple.type.35f [concrete]
// CHECK:STDOUT:   %.bcc: %pattern_type.354 = tuple_pattern (%x.patt.16f, %y.patt.ac0) [concrete]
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
// CHECK:STDOUT:   %AddWith.type.5d6: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.bd5: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.05a(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.339: %Int.as.AddWith.impl.Op.type.bd5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %U.51d: %ImplicitAs.type.7163d0.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.abf: <witness> = impl_witness imports.%AddWith.impl_witness_table.f9e, @Int.as.AddWith.impl.05a(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.facet.c42: %AddWith.type.5d6 = facet_value %i32, (%AddWith.impl_witness.abf) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.471: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.c42) [concrete]
// CHECK:STDOUT:   %.1f18: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.471, %AddWith.facet.c42 [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.85f: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.05a(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.e4c: %Int.as.AddWith.impl.Op.type.85f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.453: <specific function> = specific_function %Int.as.AddWith.impl.Op.e4c, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %bound_method.86b: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.aad: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.310 [concrete]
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
// CHECK:STDOUT:   %Construct.type: type = fn_type @Construct [concrete]
// CHECK:STDOUT:   %Construct: %Construct.type = struct_value () [concrete]
// CHECK:STDOUT:   %b.patt.688: %pattern_type.94f = value_binding_pattern b [concrete]
// CHECK:STDOUT:   %int_20.5cd: Core.IntLiteral = int_value 20 [concrete]
// CHECK:STDOUT:   %int_22.aa7: Core.IntLiteral = int_value 22 [concrete]
// CHECK:STDOUT:   %P.Both.specific_fn: <specific function> = specific_function %P.Both.c61, @P.Both(%i32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.37e: <bound method> = bound_method %int_20.5cd, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.a50: <bound method> = bound_method %int_20.5cd, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_20.2dc: %i32 = int_value 20 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.6b5: <bound method> = bound_method %int_22.aa7, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.5c7: <bound method> = bound_method %int_22.aa7, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_22.aab: %i32 = int_value 22 [concrete]
// CHECK:STDOUT:   %int_42.20e: Core.IntLiteral = int_value 42 [concrete]
// CHECK:STDOUT:   %SubWith.type.4af: type = facet_type <@SubWith, @SubWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.71af51.1: type = fn_type @Int.as.SubWith.impl.Op.2, @Int.as.SubWith.impl.393(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.e9451c.1: %Int.as.SubWith.impl.Op.type.71af51.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.71af51.2: type = fn_type @Int.as.SubWith.impl.Op.3, @Int.as.SubWith.impl.393(%N, %U.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.e9451c.2: %Int.as.SubWith.impl.Op.type.71af51.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubWith.impl_witness.ddd: <witness> = impl_witness imports.%SubWith.impl_witness_table.cfe, @Int.as.SubWith.impl.393(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %SubWith.facet.962: %SubWith.type.4af = facet_value %i32, (%SubWith.impl_witness.ddd) [concrete]
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type.a2a: type = fn_type @SubWith.WithSelf.Op, @SubWith.WithSelf(Core.IntLiteral, %SubWith.facet.962) [concrete]
// CHECK:STDOUT:   %.2e1: type = fn_type_with_self_type %SubWith.WithSelf.Op.type.a2a, %SubWith.facet.962 [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.1d0fca.1: type = fn_type @Int.as.SubWith.impl.Op.3, @Int.as.SubWith.impl.393(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.f0c2ea.1: %Int.as.SubWith.impl.Op.type.1d0fca.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.1d0fca.2: type = fn_type @Int.as.SubWith.impl.Op.2, @Int.as.SubWith.impl.393(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.f0c2ea.2: %Int.as.SubWith.impl.Op.type.1d0fca.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn.ea7552.1: <specific function> = specific_function %Int.as.SubWith.impl.Op.f0c2ea.2, @Int.as.SubWith.impl.Op.2(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn.ea7552.2: <specific function> = specific_function %Int.as.SubWith.impl.Op.f0c2ea.1, @Int.as.SubWith.impl.Op.3(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8da: <bound method> = bound_method %int_42.20e, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.741: <bound method> = bound_method %int_42.20e, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_42.db5: %i32 = int_value 42 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.P: %P.type = import_ref Main//plib, P, loaded [concrete = constants.%P.generic]
// CHECK:STDOUT:   %Main.import_ref.c2f: @P.%P.Both.type (%P.Both.type.835) = import_ref Main//plib, loc3_19, loaded [symbolic = @P.%P.Both (constants.%P.Both.e3c)]
// CHECK:STDOUT:   %Main.import_ref.4c0: @P.%P (%P.e16) = import_ref Main//plib, loc6_1, loaded [symbolic = @P.%P.val (constants.%P.val.a00)]
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT:   %Core.import_ref.770450.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.622: @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.bd5) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.339)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.f9e = impl_witness_table (%Core.import_ref.770450.1, %Core.import_ref.622), @Int.as.AddWith.impl.05a [concrete]
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.abd = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9009: %Core.IntLiteral.as.Negate.impl.Op.type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %Negate.impl_witness_table = impl_witness_table (%Core.import_ref.abd, %Core.import_ref.9009), @Core.IntLiteral.as.Negate.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.770450.5 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.62c: @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.type.2 (%Int.as.SubWith.impl.Op.type.71af51.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.2 (constants.%Int.as.SubWith.impl.Op.e9451c.1)]
// CHECK:STDOUT:   %SubWith.impl_witness_table.cfe = impl_witness_table (%Core.import_ref.770450.5, %Core.import_ref.62c), @Int.as.SubWith.impl.393 [concrete]
// CHECK:STDOUT:   %Core.Op.21a: @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.type.1 (%Int.as.SubWith.impl.Op.type.71af51.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.1 (constants.%Int.as.SubWith.impl.Op.e9451c.2)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Sum.decl: %Sum.type = fn_decl @Sum [concrete = constants.%Sum] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.94f = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type.94f = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc13_22 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc13_22: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc13_22: Core.Form = init_form %i32.loc13_22 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %p.param: %P.6d4 = value_param call_param0
// CHECK:STDOUT:     %.loc13_16: type = splice_block %P [concrete = constants.%P.6d4] {
// CHECK:STDOUT:       %P.ref: %P.type = name_ref P, imports.%Main.P [concrete = constants.%P.generic]
// CHECK:STDOUT:       %i32.loc13_13: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %P: type = class_type @P, @P(constants.%i32) [concrete = constants.%P.6d4]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %P.6d4 = wrapper_binding p, %p.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Construct.decl: %Construct.type = fn_decl @Construct [concrete = constants.%Construct] {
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
// CHECK:STDOUT: fn @Sum(%p.param: %P.6d4) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %P.6d4 = name_ref p, %p
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %x.patt: %pattern_type.d94 = value_binding_pattern x [concrete = constants.%x.patt.16f]
// CHECK:STDOUT:     %y.patt: %pattern_type.d94 = value_binding_pattern y [concrete = constants.%y.patt.ac0]
// CHECK:STDOUT:     %.loc15_30: %pattern_type.354 = tuple_pattern (%x.patt, %y.patt) [concrete = constants.%.bcc]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc15: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc15_32.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc15_32.1: <bound method> = bound_method %int_0.loc15, %impl.elem0.loc15_32.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:   %specific_fn.loc15_32.1: <specific function> = specific_function %impl.elem0.loc15_32.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc15_32.2: <bound method> = bound_method %int_0.loc15, %specific_fn.loc15_32.1 [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15: init %u1 = call %bound_method.loc15_32.2(%int_0.loc15) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc15_32.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc15_32.2: %u1 = converted %int_0.loc15, %.loc15_32.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc15_32.3: ref %u1 = class_element_access %p.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc15_32.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc15_32.3: <bound method> = bound_method %.loc15_32.2, %impl.elem0.loc15_32.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.fd1]
// CHECK:STDOUT:   %specific_fn.loc15_32.2: <specific function> = specific_function %impl.elem0.loc15_32.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc15_32.4: <bound method> = bound_method %.loc15_32.2, %specific_fn.loc15_32.2 [concrete = constants.%bound_method.c5d]
// CHECK:STDOUT:   %.loc15_32.4: %u1 = acquire_value %.loc15_32.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc15: init bool = call %bound_method.loc15_32.4(%.loc15_32.2, %.loc15_32.4)
// CHECK:STDOUT:   %.loc15_32.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc15
// CHECK:STDOUT:   %.loc15_32.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc15, %.loc15_32.5
// CHECK:STDOUT:   if %.loc15_32.6 br !match.case.then.loc15 else br !match.case.else.loc15
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc15:
// CHECK:STDOUT:   %.loc15_32.7: ref %.434 = class_element_access %p.ref, element1
// CHECK:STDOUT:   %.loc15_32.8: ref %tuple.type.35f = class_element_access %.loc15_32.7, element0
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %.loc15_32.8, element0
// CHECK:STDOUT:   %tuple.elem1: ref %i32 = tuple_access %.loc15_32.8, element1
// CHECK:STDOUT:   %.loc15_32.9: %i32 = acquire_value %tuple.elem0
// CHECK:STDOUT:   %i32.loc15_19: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %x: %i32 = wrapper_binding x, %.loc15_32.9
// CHECK:STDOUT:   %.loc15_32.10: %i32 = acquire_value %tuple.elem1
// CHECK:STDOUT:   %i32.loc15_27: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %y: %i32 = wrapper_binding y, %.loc15_32.10
// CHECK:STDOUT:   %x.ref: %i32 = name_ref x, %x
// CHECK:STDOUT:   %y.ref: %i32 = name_ref y, %y
// CHECK:STDOUT:   %impl.elem1.loc15: %.1f18 = impl_witness_access constants.%AddWith.impl_witness.abf, element1 [concrete = constants.%Int.as.AddWith.impl.Op.e4c]
// CHECK:STDOUT:   %bound_method.loc15_46.1: <bound method> = bound_method %x.ref, %impl.elem1.loc15
// CHECK:STDOUT:   %specific_fn.loc15_46: <specific function> = specific_function %impl.elem1.loc15, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.453]
// CHECK:STDOUT:   %bound_method.loc15_46.2: <bound method> = bound_method %x.ref, %specific_fn.loc15_46
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc15_46.2(%x.ref, %y.ref)
// CHECK:STDOUT:   return %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc15:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.94f = expr_pattern %Neither.ref [concrete] in {
// CHECK:STDOUT:       %.loc16_10.2: %P.6d4 = specific_constant imports.%Main.import_ref.4c0, @P(constants.%i32) [concrete = constants.%P.val.37c]
// CHECK:STDOUT:       %Neither.ref: %P.6d4 = name_ref Neither, %.loc16_10.2 [concrete = constants.%P.val.37c]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc16_10.1: %P.6d4 = splice_block %Neither.ref [concrete = constants.%P.val.37c] {
// CHECK:STDOUT:     %.loc16_10.2: %P.6d4 = specific_constant imports.%Main.import_ref.4c0, @P(constants.%i32) [concrete = constants.%P.val.37c]
// CHECK:STDOUT:     %Neither.ref: %P.6d4 = name_ref Neither, %.loc16_10.2 [concrete = constants.%P.val.37c]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_1.loc16: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc16_19.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc16_19.1: <bound method> = bound_method %int_1.loc16, %impl.elem0.loc16_19.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc16_19.1: <specific function> = specific_function %impl.elem0.loc16_19.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc16_19.2: <bound method> = bound_method %int_1.loc16, %specific_fn.loc16_19.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_19: init %u1 = call %bound_method.loc16_19.2(%int_1.loc16) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc16_19.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_19 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc16_19.2: %u1 = converted %int_1.loc16, %.loc16_19.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc16_19.3: ref %u1 = class_element_access %p.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc16_19.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc16_19.3: <bound method> = bound_method %.loc16_19.2, %impl.elem0.loc16_19.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:   %specific_fn.loc16_19.2: <specific function> = specific_function %impl.elem0.loc16_19.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc16_19.4: <bound method> = bound_method %.loc16_19.2, %specific_fn.loc16_19.2 [concrete = constants.%bound_method.6e8]
// CHECK:STDOUT:   %.loc16_19.4: %u1 = acquire_value %.loc16_19.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc16: init bool = call %bound_method.loc16_19.4(%.loc16_19.2, %.loc16_19.4)
// CHECK:STDOUT:   %.loc16_19.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc16
// CHECK:STDOUT:   %.loc16_19.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc16, %.loc16_19.5
// CHECK:STDOUT:   if %.loc16_19.6 br !match.case.then.loc16 else br !match.case.else.loc16
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc16:
// CHECK:STDOUT:   %int_0.loc16: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc16_32: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc16_32.1: <bound method> = bound_method %int_0.loc16, %impl.elem0.loc16_32 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc16_32: <specific function> = specific_function %impl.elem0.loc16_32, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc16_32.2: <bound method> = bound_method %int_0.loc16, %specific_fn.loc16_32 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_32: init %i32 = call %bound_method.loc16_32.2(%int_0.loc16) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc16_32: init %i32 = converted %int_0.loc16, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16_32 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc16_32
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc16:
// CHECK:STDOUT:   br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT: !match.done:
// CHECK:STDOUT:   %int_1.loc19: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1.loc19: %.325 = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %bound_method.loc19_10: <bound method> = bound_method %int_1.loc19, %impl.elem1.loc19 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.call: init Core.IntLiteral = call %bound_method.loc19_10(%int_1.loc19) [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %impl.elem0.loc19: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc19_12.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %impl.elem0.loc19 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.0c3]
// CHECK:STDOUT:   %specific_fn.loc19: <specific function> = specific_function %impl.elem0.loc19, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc19_12.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %specific_fn.loc19 [concrete = constants.%bound_method.8ca]
// CHECK:STDOUT:   %.loc19_10.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %.loc19_10.2: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call, %.loc19_10.1 [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19: init %i32 = call %bound_method.loc19_12.2(%.loc19_10.2) [concrete = constants.%int_-1.782]
// CHECK:STDOUT:   %.loc19_12: init %i32 = converted %Core.IntLiteral.as.Negate.impl.Op.call, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19 [concrete = constants.%int_-1.782]
// CHECK:STDOUT:   return %.loc19_12
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Construct() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %P.ref.loc23_19: %P.type = name_ref P, imports.%Main.P [concrete = constants.%P.generic]
// CHECK:STDOUT:   %i32.loc23_21: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %P.loc23_24: type = class_type @P, @P(constants.%i32) [concrete = constants.%P.6d4]
// CHECK:STDOUT:   %.loc23_25: %P.Both.type.a84 = specific_constant imports.%Main.import_ref.c2f, @P(constants.%i32) [concrete = constants.%P.Both.c61]
// CHECK:STDOUT:   %Both.ref: %P.Both.type.a84 = name_ref Both, %.loc23_25 [concrete = constants.%P.Both.c61]
// CHECK:STDOUT:   %int_20: Core.IntLiteral = int_value 20 [concrete = constants.%int_20.5cd]
// CHECK:STDOUT:   %int_22: Core.IntLiteral = int_value 22 [concrete = constants.%int_22.aa7]
// CHECK:STDOUT:   %P.Both.specific_fn: <specific function> = specific_function %Both.ref, @P.Both(constants.%i32) [concrete = constants.%P.Both.specific_fn]
// CHECK:STDOUT:   %.loc23_37.1: ref %P.6d4 = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc23_31: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc23_31.1: <bound method> = bound_method %int_20, %impl.elem0.loc23_31 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.37e]
// CHECK:STDOUT:   %specific_fn.loc23_31: <specific function> = specific_function %impl.elem0.loc23_31, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc23_31.2: <bound method> = bound_method %int_20, %specific_fn.loc23_31 [concrete = constants.%bound_method.a50]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23_31: init %i32 = call %bound_method.loc23_31.2(%int_20) [concrete = constants.%int_20.2dc]
// CHECK:STDOUT:   %.loc23_31.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23_31 [concrete = constants.%int_20.2dc]
// CHECK:STDOUT:   %.loc23_31.2: %i32 = converted %int_20, %.loc23_31.1 [concrete = constants.%int_20.2dc]
// CHECK:STDOUT:   %impl.elem0.loc23_35: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc23_35.1: <bound method> = bound_method %int_22, %impl.elem0.loc23_35 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.6b5]
// CHECK:STDOUT:   %specific_fn.loc23_35: <specific function> = specific_function %impl.elem0.loc23_35, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc23_35.2: <bound method> = bound_method %int_22, %specific_fn.loc23_35 [concrete = constants.%bound_method.5c7]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23_35: init %i32 = call %bound_method.loc23_35.2(%int_22) [concrete = constants.%int_22.aab]
// CHECK:STDOUT:   %.loc23_35.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23_35 [concrete = constants.%int_22.aab]
// CHECK:STDOUT:   %.loc23_35.2: %i32 = converted %int_22, %.loc23_35.1 [concrete = constants.%int_22.aab]
// CHECK:STDOUT:   %P.Both.call: init %P.6d4 to %.loc23_37.1 = call %P.Both.specific_fn(%.loc23_31.2, %.loc23_35.2)
// CHECK:STDOUT:   %.loc23_37.2: ref %P.6d4 = temporary %.loc23_37.1, %P.Both.call
// CHECK:STDOUT:   %.loc23_37.3: %P.6d4 = acquire_value %.loc23_37.2
// CHECK:STDOUT:   %.loc23_15: type = splice_block %P.loc23_15 [concrete = constants.%P.6d4] {
// CHECK:STDOUT:     %P.ref.loc23_10: %P.type = name_ref P, imports.%Main.P [concrete = constants.%P.generic]
// CHECK:STDOUT:     %i32.loc23_12: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %P.loc23_15: type = class_type @P, @P(constants.%i32) [concrete = constants.%P.6d4]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %b: %P.6d4 = wrapper_binding b, %.loc23_37.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %b.patt: %pattern_type.94f = value_binding_pattern b [concrete = constants.%b.patt.688]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Sum.ref: %Sum.type = name_ref Sum, file.%Sum.decl [concrete = constants.%Sum]
// CHECK:STDOUT:   %b.ref: %P.6d4 = name_ref b, %b
// CHECK:STDOUT:   %Sum.call: init %i32 = call %Sum.ref(%b.ref)
// CHECK:STDOUT:   %int_42: Core.IntLiteral = int_value 42 [concrete = constants.%int_42.20e]
// CHECK:STDOUT:   %impl.elem1: %.2e1 = impl_witness_access constants.%SubWith.impl_witness.ddd, element1 [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.2]
// CHECK:STDOUT:   %bound_method.loc24_17.1: <bound method> = bound_method %Sum.call, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc24_17: <specific function> = specific_function %impl.elem1, @Int.as.SubWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.specific_fn.ea7552.1]
// CHECK:STDOUT:   %bound_method.loc24_17.2: <bound method> = bound_method %Sum.call, %specific_fn.loc24_17
// CHECK:STDOUT:   %.loc24_15.1: %i32 = value_of_initializer %Sum.call
// CHECK:STDOUT:   %.loc24_15.2: %i32 = converted %Sum.call, %.loc24_15.1
// CHECK:STDOUT:   %.loc24_17: %Int.as.SubWith.impl.Op.type.1d0fca.1 = specific_constant imports.%Core.Op.21a, @Int.as.SubWith.impl.393(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.SubWith.impl.Op.type.1d0fca.1 = name_ref Op, %.loc24_17 [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.1]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.bound: <bound method> = bound_method %.loc24_15.2, %Op.ref
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.SubWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.specific_fn.ea7552.2]
// CHECK:STDOUT:   %bound_method.loc24_17.3: <bound method> = bound_method %.loc24_15.2, %Int.as.SubWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc24: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc24_19.1: <bound method> = bound_method %int_42, %impl.elem0.loc24 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8da]
// CHECK:STDOUT:   %specific_fn.loc24_19: <specific function> = specific_function %impl.elem0.loc24, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc24_19.2: <bound method> = bound_method %int_42, %specific_fn.loc24_19 [concrete = constants.%bound_method.741]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc24: init %i32 = call %bound_method.loc24_19.2(%int_42) [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %.loc24_19.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc24 [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %.loc24_19.2: %i32 = converted %int_42, %.loc24_19.1 [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.call: init %i32 = call %bound_method.loc24_17.3(%.loc24_15.2, %.loc24_19.2)
// CHECK:STDOUT:   return %Int.as.SubWith.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_37.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_37.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_37.3(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_37.4(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_37.5(%self.param: ref %tuple.type.35f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_37.6(%self.param: ref %.434) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_37.7(%self.param: ref %struct_type.discriminant.payload.6f3) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc23_37.8(%self.param: ref %P.6d4) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: --- symbolic.carbon = $symbolic
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %P.type: type = parameterized_class_name_type @P [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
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
// CHECK:STDOUT:   %tuple.type.39d: type = tuple_type (%T.d9f, %T.d9f) [symbolic]
// CHECK:STDOUT:   %.9275: type = custom_layout_type {size=0, align=0, .Both@0: %tuple.type.39d} [symbolic]
// CHECK:STDOUT:   %struct_type.discriminant.payload.696: type = struct_type {.discriminant: %u1, .payload: %.9275} [symbolic]
// CHECK:STDOUT:   %complete_type.ba8: <witness> = complete_type_witness %struct_type.discriminant.payload.696 [symbolic]
// CHECK:STDOUT:   %struct_type.discriminant: type = struct_type {.discriminant: %u1} [concrete]
// CHECK:STDOUT:   %_.param_patt.79b9e1.1: %pattern_type.e6836e.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %_.patt.2a881a.1: %pattern_type.e6836e.1 = wrapper_binding_pattern _, %_.param_patt.79b9e1.1 [symbolic]
// CHECK:STDOUT:   %.ed6: Core.Form = init_form %P.e16 [symbolic]
// CHECK:STDOUT:   %pattern_type.2d5: type = pattern_type %P.e16 [symbolic]
// CHECK:STDOUT:   %return.param_patt.73d: %pattern_type.2d5 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.809: %pattern_type.2d5 = return_slot_pattern %return.param_patt.73d, %P.e16 [symbolic]
// CHECK:STDOUT:   %P.Both.type.835: type = fn_type @P.Both, @P(%T.d9f) [symbolic]
// CHECK:STDOUT:   %P.Both.e3c: %P.Both.type.835 = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete.27e: <witness> = require_complete_type %P.e16 [symbolic]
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
// CHECK:STDOUT:   %uninit.01b: %.9275 = uninitialized_value [symbolic]
// CHECK:STDOUT:   %P.val.3a0: %P.e16 = struct_value (%int_0.97a, %uninit.01b) [symbolic]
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
// CHECK:STDOUT:   %P.val.a00: %P.e16 = struct_value (%int_1.5c2, %uninit.01b) [symbolic]
// CHECK:STDOUT:   %.801: ref %P.e16 = temporary invalid, %P.val.a00 [symbolic]
// CHECK:STDOUT:   %U.patt.f66: %pattern_type.e48 = symbolic_binding_pattern U, 0 [symbolic]
// CHECK:STDOUT:   %U.d9f: type = symbolic_binding U, 0 [symbolic]
// CHECK:STDOUT:   %pattern_type.e6836e.4: type = pattern_type %U.d9f [symbolic]
// CHECK:STDOUT:   %_.param_patt.79b9e1.2: %pattern_type.e6836e.4 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %_.patt.2a881a.2: %pattern_type.e6836e.4 = wrapper_binding_pattern _, %_.param_patt.79b9e1.2 [symbolic]
// CHECK:STDOUT:   %Discard.type: type = fn_type @Discard [concrete]
// CHECK:STDOUT:   %Discard: %Discard.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.4b70cb.2: <witness> = require_complete_type %U.d9f [symbolic]
// CHECK:STDOUT:   %p.param_patt.d8e: %pattern_type.2d5 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %p.patt.50d: %pattern_type.2d5 = wrapper_binding_pattern p, %p.param_patt.d8e [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Classify.type: type = fn_type @Classify [concrete]
// CHECK:STDOUT:   %Classify: %Classify.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %a.patt.c61: %pattern_type.e6836e.1 = value_binding_pattern a [symbolic]
// CHECK:STDOUT:   %b.patt.941: %pattern_type.e6836e.1 = value_binding_pattern b [symbolic]
// CHECK:STDOUT:   %pattern_type.5ea: type = pattern_type %tuple.type.39d [symbolic]
// CHECK:STDOUT:   %.d05: %pattern_type.5ea = tuple_pattern (%a.patt.c61, %b.patt.941) [symbolic]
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
// CHECK:STDOUT:   %Discard.specific_fn.c86: <specific function> = specific_function %Discard, @Discard(%T.d9f) [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d40: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet.d40 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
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
// CHECK:STDOUT:   %P.6d4: type = class_type @P, @P(%i32) [concrete]
// CHECK:STDOUT:   %pattern_type.94f: type = pattern_type %P.6d4 [concrete]
// CHECK:STDOUT:   %p.param_patt.983: %pattern_type.94f = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt.c20: %pattern_type.94f = wrapper_binding_pattern p, %p.param_patt.983 [concrete]
// CHECK:STDOUT:   %Call.type: type = fn_type @Call [concrete]
// CHECK:STDOUT:   %Call: %Call.type = struct_value () [concrete]
// CHECK:STDOUT:   %x.param_patt.051: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.0f7: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt.051 [concrete]
// CHECK:STDOUT:   %y.param_patt.665: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt.e18: %pattern_type.d94 = wrapper_binding_pattern y, %y.param_patt.665 [concrete]
// CHECK:STDOUT:   %tuple.type.35f: type = tuple_type (%i32, %i32) [concrete]
// CHECK:STDOUT:   %.434: type = custom_layout_type {size=8, align=4, .Both@0: %tuple.type.35f} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.6f3: type = struct_type {.discriminant: %u1, .payload: %.434} [concrete]
// CHECK:STDOUT:   %complete_type.15f: <witness> = complete_type_witness %struct_type.discriminant.payload.6f3 [concrete]
// CHECK:STDOUT:   %P.Both.type.a84: type = fn_type @P.Both, @P(%i32) [concrete]
// CHECK:STDOUT:   %P.Both.c61: %P.Both.type.a84 = struct_value () [concrete]
// CHECK:STDOUT:   %uninit.e1a: %.434 = uninitialized_value [concrete]
// CHECK:STDOUT:   %P.val.37c: %P.6d4 = struct_value (%int_1.5c2, %uninit.e1a) [concrete]
// CHECK:STDOUT:   %.195: ref %P.6d4 = temporary invalid, %P.val.37c [concrete]
// CHECK:STDOUT:   %Classify.specific_fn: <specific function> = specific_function %Classify, @Classify(%i32) [concrete]
// CHECK:STDOUT:   %a.patt.413: %pattern_type.d94 = value_binding_pattern a [concrete]
// CHECK:STDOUT:   %b.patt.094: %pattern_type.d94 = value_binding_pattern b [concrete]
// CHECK:STDOUT:   %pattern_type.354: type = pattern_type %tuple.type.35f [concrete]
// CHECK:STDOUT:   %.c1d: %pattern_type.354 = tuple_pattern (%a.patt.413, %b.patt.094) [concrete]
// CHECK:STDOUT:   %_.param_patt.477: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %_.patt.493: %pattern_type.d94 = wrapper_binding_pattern _, %_.param_patt.477 [concrete]
// CHECK:STDOUT:   %Discard.specific_fn.d81: <specific function> = specific_function %Discard, @Discard(%i32) [concrete]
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
// CHECK:STDOUT:   %Core.import_ref.6f5: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.abd = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9009: %Core.IntLiteral.as.Negate.impl.Op.type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %Negate.impl_witness_table = impl_witness_table (%Core.import_ref.abd, %Core.import_ref.9009), @Core.IntLiteral.as.Negate.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %P.Both.decl: @P.%P.Both.type (%P.Both.type.835) = fn_decl @P.Both [symbolic = @P.%P.Both (constants.%P.Both.e3c)] {
// CHECK:STDOUT:     %_.param_patt.loc16_19.1: @P.Both.%pattern_type.loc16_19.1 (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %_.param_patt.loc16_19.3 (constants.%_.param_patt.79b9e1.1)]
// CHECK:STDOUT:     %_.patt.loc16_19.1: @P.Both.%pattern_type.loc16_19.1 (%pattern_type.e6836e.1) = wrapper_binding_pattern _, %_.param_patt.loc16_19.1 [symbolic = %_.patt.loc16_19.3 (constants.%_.patt.2a881a.1)]
// CHECK:STDOUT:     %_.param_patt.loc16_19.2: @P.Both.%pattern_type.loc16_19.1 (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %_.param_patt.loc16_19.3 (constants.%_.param_patt.79b9e1.1)]
// CHECK:STDOUT:     %_.patt.loc16_19.2: @P.Both.%pattern_type.loc16_19.1 (%pattern_type.e6836e.1) = wrapper_binding_pattern _, %_.param_patt.loc16_19.2 [symbolic = %_.patt.loc16_19.3 (constants.%_.patt.2a881a.1)]
// CHECK:STDOUT:     %return.param_patt.loc16_19.1: @P.Both.%pattern_type.loc16_19.2 (%pattern_type.2d5) = out_param_pattern [symbolic = %return.param_patt.loc16_19.2 (constants.%return.param_patt.73d)]
// CHECK:STDOUT:     %return.patt.loc16_19.1: @P.Both.%pattern_type.loc16_19.2 (%pattern_type.2d5) = return_slot_pattern %return.param_patt.loc16_19.1, %P.loc16_19.2 [symbolic = %return.patt.loc16_19.2 (constants.%return.patt.809)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %P.loc16_19.2: type = class_type @P, @P(constants.%T.d9f) [symbolic = %P.loc16_19.1 (constants.%P.e16)]
// CHECK:STDOUT:     %.loc16_19.11: Core.Form = init_form %P.loc16_19.2 [symbolic = %.loc16_19.9 (constants.%.ed6)]
// CHECK:STDOUT:     %_.param.loc16_19.1: @P.Both.%T (%T.d9f) = value_param call_param0
// CHECK:STDOUT:     %_.loc16_19.1: @P.Both.%T (%T.d9f) = wrapper_binding _, %_.param.loc16_19.1
// CHECK:STDOUT:     %_.param.loc16_19.2: @P.Both.%T (%T.d9f) = value_param call_param1
// CHECK:STDOUT:     %_.loc16_19.2: @P.Both.%T (%T.d9f) = wrapper_binding _, %_.param.loc16_19.2
// CHECK:STDOUT:     %return.param: ref @P.Both.%P.loc16_19.1 (%P.e16) = out_param call_param2
// CHECK:STDOUT:     %return: ref @P.Both.%P.loc16_19.1 (%P.e16) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %P.decl: %P.type = class_decl @P [concrete = constants.%P.generic] {
// CHECK:STDOUT:     %T.patt.loc16_11.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc16_11.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc16_13.1: type = splice_block %.loc16_13.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc16_13.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc16_11.2: type = symbolic_binding T, 0 [symbolic = %T.loc16_11.1 (constants.%T.d9f)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Discard.decl: %Discard.type = fn_decl @Discard [concrete = constants.%Discard] {
// CHECK:STDOUT:     %U.patt.loc21_13.1: %pattern_type.e48 = symbolic_binding_pattern U, 0 [symbolic = %U.patt.loc21_13.2 (constants.%U.patt.f66)]
// CHECK:STDOUT:     %_.param_patt.loc21_22.1: @Discard.%pattern_type (%pattern_type.e6836e.4) = value_param_pattern [symbolic = %_.param_patt.loc21_22.2 (constants.%_.param_patt.79b9e1.2)]
// CHECK:STDOUT:     %_.patt.loc21_22.1: @Discard.%pattern_type (%pattern_type.e6836e.4) = wrapper_binding_pattern _, %_.param_patt.loc21_22.1 [symbolic = %_.patt.loc21_22.2 (constants.%_.patt.2a881a.2)]
// CHECK:STDOUT:     %_.param_patt.loc21_28: @Discard.%pattern_type (%pattern_type.e6836e.4) = value_param_pattern [symbolic = %_.param_patt.loc21_22.2 (constants.%_.param_patt.79b9e1.2)]
// CHECK:STDOUT:     %_.patt.loc21_28: @Discard.%pattern_type (%pattern_type.e6836e.4) = wrapper_binding_pattern _, %_.param_patt.loc21_28 [symbolic = %_.patt.loc21_22.2 (constants.%_.patt.2a881a.2)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc21_15.1: type = splice_block %.loc21_15.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc21_15.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %U.loc21_13.2: type = symbolic_binding U, 0 [symbolic = %U.loc21_13.1 (constants.%U.d9f)]
// CHECK:STDOUT:     %_.param.loc21_22: @Discard.%U.loc21_13.1 (%U.d9f) = value_param call_param0
// CHECK:STDOUT:     %U.ref.loc21_24: type = name_ref U, %U.loc21_13.2 [symbolic = %U.loc21_13.1 (constants.%U.d9f)]
// CHECK:STDOUT:     %_.loc21_22: @Discard.%U.loc21_13.1 (%U.d9f) = wrapper_binding _, %_.param.loc21_22
// CHECK:STDOUT:     %_.param.loc21_28: @Discard.%U.loc21_13.1 (%U.d9f) = value_param call_param1
// CHECK:STDOUT:     %U.ref.loc21_30: type = name_ref U, %U.loc21_13.2 [symbolic = %U.loc21_13.1 (constants.%U.d9f)]
// CHECK:STDOUT:     %_.loc21_28: @Discard.%U.loc21_13.1 (%U.d9f) = wrapper_binding _, %_.param.loc21_28
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Classify.decl: %Classify.type = fn_decl @Classify [concrete = constants.%Classify] {
// CHECK:STDOUT:     %T.patt.loc23_14.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc23_14.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:     %p.param_patt.loc23_23.1: @Classify.%pattern_type.loc23 (%pattern_type.2d5) = value_param_pattern [symbolic = %p.param_patt.loc23_23.2 (constants.%p.param_patt.d8e)]
// CHECK:STDOUT:     %p.patt.loc23_23.1: @Classify.%pattern_type.loc23 (%pattern_type.2d5) = wrapper_binding_pattern p, %p.param_patt.loc23_23.1 [symbolic = %p.patt.loc23_23.2 (constants.%p.patt.50d)]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc23_34: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %.loc23_16.1: type = splice_block %.loc23_16.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc23_16.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc23_14.2: type = symbolic_binding T, 0 [symbolic = %T.loc23_14.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %p.param: @Classify.%P.loc23_28.1 (%P.e16) = value_param call_param0
// CHECK:STDOUT:     %.loc23_28: type = splice_block %P.loc23_28.2 [symbolic = %P.loc23_28.1 (constants.%P.e16)] {
// CHECK:STDOUT:       %P.ref: %P.type = name_ref P, file.%P.decl [concrete = constants.%P.generic]
// CHECK:STDOUT:       %T.ref.loc23: type = name_ref T, %T.loc23_14.2 [symbolic = %T.loc23_14.1 (constants.%T.d9f)]
// CHECK:STDOUT:       %P.loc23_28.2: type = class_type @P, @P(constants.%T.d9f) [symbolic = %P.loc23_28.1 (constants.%P.e16)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: @Classify.%P.loc23_28.1 (%P.e16) = wrapper_binding p, %p.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Call.decl: %Call.type = fn_decl @Call [concrete = constants.%Call] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.94f = value_param_pattern [concrete = constants.%p.param_patt.983]
// CHECK:STDOUT:     %p.patt: %pattern_type.94f = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt.c20]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc35_23 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc35_23: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc35_23: Core.Form = init_form %i32.loc35_23 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %p.param: %P.6d4 = value_param call_param0
// CHECK:STDOUT:     %.loc35_17: type = splice_block %P [concrete = constants.%P.6d4] {
// CHECK:STDOUT:       %P.ref: %P.type = name_ref P, file.%P.decl [concrete = constants.%P.generic]
// CHECK:STDOUT:       %i32.loc35_14: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %P: type = class_type @P, @P(constants.%i32) [concrete = constants.%P.6d4]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %P.6d4 = wrapper_binding p, %p.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @P(%T.loc16_11.2: type) {
// CHECK:STDOUT:   %T.patt.loc16_11.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc16_11.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc16_11.1: type = symbolic_binding T, 0 [symbolic = %T.loc16_11.1 (constants.%T.d9f)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc16_11.1 [symbolic = %pattern_type (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %x.param_patt: @P.%pattern_type (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %x.param_patt (constants.%x.param_patt.488)]
// CHECK:STDOUT:   %x.patt: @P.%pattern_type (%pattern_type.e6836e.1) = wrapper_binding_pattern x, %x.param_patt [symbolic = %x.patt (constants.%x.patt.c5e)]
// CHECK:STDOUT:   %y.param_patt: @P.%pattern_type (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %y.param_patt (constants.%y.param_patt.dea)]
// CHECK:STDOUT:   %y.patt: @P.%pattern_type (%pattern_type.e6836e.1) = wrapper_binding_pattern y, %y.param_patt [symbolic = %y.patt (constants.%y.patt.86c)]
// CHECK:STDOUT:   %require_complete.loc17: <witness> = require_complete_type %T.loc16_11.1 [symbolic = %require_complete.loc17 (constants.%require_complete.4b70cb.1)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T.loc16_11.1, %T.loc16_11.1) [symbolic = %tuple.type (constants.%tuple.type.39d)]
// CHECK:STDOUT:   %.loc19_1.14: type = custom_layout_type {size=0, align=0, .Both@0: @P.%tuple.type (%tuple.type.39d)} [symbolic = %.loc19_1.14 (constants.%.9275)]
// CHECK:STDOUT:   %struct_type.discriminant.payload: type = struct_type {.discriminant: %u1, .payload: @P.%.loc19_1.14 (%.9275)} [symbolic = %struct_type.discriminant.payload (constants.%struct_type.discriminant.payload.696)]
// CHECK:STDOUT:   %complete_type.loc19_1.2: <witness> = complete_type_witness %struct_type.discriminant.payload [symbolic = %complete_type.loc19_1.2 (constants.%complete_type.ba8)]
// CHECK:STDOUT:   %P.Both.type: type = fn_type @P.Both, @P(%T.loc16_11.1) [symbolic = %P.Both.type (constants.%P.Both.type.835)]
// CHECK:STDOUT:   %P.Both: @P.%P.Both.type (%P.Both.type.835) = struct_value () [symbolic = %P.Both (constants.%P.Both.e3c)]
// CHECK:STDOUT:   %P: type = class_type @P, @P(%T.loc16_11.1) [symbolic = %P (constants.%P.e16)]
// CHECK:STDOUT:   %require_complete.loc19: <witness> = require_complete_type %P [symbolic = %require_complete.loc19 (constants.%require_complete.27e)]
// CHECK:STDOUT:   %uninit.loc19_1.2: @P.%.loc19_1.14 (%.9275) = uninitialized_value [symbolic = %uninit.loc19_1.2 (constants.%uninit.01b)]
// CHECK:STDOUT:   %P.val: @P.%P (%P.e16) = struct_value (constants.%int_1.5c2, %uninit.loc19_1.2) [symbolic = %P.val (constants.%P.val.a00)]
// CHECK:STDOUT:   %.loc19_1.15: ref @P.%P (%P.e16) = temporary invalid, %P.val [symbolic = %.loc19_1.15 (constants.%.801)]
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     %x.param: @P.%T.loc16_11.1 (%T.d9f) = value_param call_param0
// CHECK:STDOUT:     %T.ref.loc17_11: type = name_ref T, %T.loc16_11.2 [symbolic = %T.loc16_11.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %x: @P.%T.loc16_11.1 (%T.d9f) = wrapper_binding x, %x.param
// CHECK:STDOUT:     %y.param: @P.%T.loc16_11.1 (%T.d9f) = value_param call_param1
// CHECK:STDOUT:     %T.ref.loc17_17: type = name_ref T, %T.loc16_11.2 [symbolic = %T.loc16_11.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %y: @P.%T.loc16_11.1 (%T.d9f) = wrapper_binding y, %y.param
// CHECK:STDOUT:     %.loc19_1.1: type = custom_layout_type {size=0, align=0, .Both@0: %tuple.type.39d} [symbolic = %.loc19_1.14 (constants.%.9275)]
// CHECK:STDOUT:     %complete_type.loc19_1.1: <witness> = complete_type_witness constants.%struct_type.discriminant.payload.696 [symbolic = %complete_type.loc19_1.2 (constants.%complete_type.ba8)]
// CHECK:STDOUT:     %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem0.loc19_1.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:     %bound_method.loc19_1.1: <bound method> = bound_method %int_1, %impl.elem0.loc19_1.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:     %specific_fn.loc19_1.1: <specific function> = specific_function %impl.elem0.loc19_1.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:     %bound_method.loc19_1.2: <bound method> = bound_method %int_1, %specific_fn.loc19_1.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc19_1.2(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc19_1.2: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc19_1.3: %u1 = converted %int_1, %.loc19_1.2 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc19_1.4: %struct_type.discriminant = struct_literal (%.loc19_1.3) [concrete = constants.%struct]
// CHECK:STDOUT:     %impl.elem0.loc19_1.2: %.b74 = impl_witness_access constants.%Copy.impl_witness.dff, element0 [concrete = constants.%UInt.as.Copy.impl.Op.028]
// CHECK:STDOUT:     %bound_method.loc19_1.3: <bound method> = bound_method %.loc19_1.3, %impl.elem0.loc19_1.2 [concrete = constants.%UInt.as.Copy.impl.Op.bound]
// CHECK:STDOUT:     %specific_fn.loc19_1.2: <specific function> = specific_function %impl.elem0.loc19_1.2, @UInt.as.Copy.impl.Op(constants.%int_1.5b8) [concrete = constants.%UInt.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc19_1.4: <bound method> = bound_method %.loc19_1.3, %specific_fn.loc19_1.2 [concrete = constants.%bound_method.357]
// CHECK:STDOUT:     %UInt.as.Copy.impl.Op.call: init %u1 = call %bound_method.loc19_1.4(%.loc19_1.3) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc19_1.5: ref @P.%P (%P.e16) = temporary_storage
// CHECK:STDOUT:     %.loc19_1.6: ref %u1 = class_element_access %.loc19_1.5, element0
// CHECK:STDOUT:     %.loc19_1.7: init %u1 to %.loc19_1.6 = in_place_init %UInt.as.Copy.impl.Op.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc19_1.8: ref @P.%.loc19_1.14 (%.9275) = class_element_access %.loc19_1.5, element1
// CHECK:STDOUT:     %uninit.loc19_1.1: @P.%.loc19_1.14 (%.9275) = uninitialized_value [symbolic = %uninit.loc19_1.2 (constants.%uninit.01b)]
// CHECK:STDOUT:     %.loc19_1.9: init @P.%.loc19_1.14 (%.9275) to %.loc19_1.8 = in_place_init %uninit.loc19_1.1 [symbolic = %uninit.loc19_1.2 (constants.%uninit.01b)]
// CHECK:STDOUT:     %.loc19_1.10: init @P.%P (%P.e16) to %.loc19_1.5 = class_init (%.loc19_1.7, %.loc19_1.9) [symbolic = %P.val (constants.%P.val.a00)]
// CHECK:STDOUT:     %.loc19_1.11: init @P.%P (%P.e16) = converted %.loc19_1.4, %.loc19_1.10 [symbolic = %P.val (constants.%P.val.a00)]
// CHECK:STDOUT:     %.loc19_1.12: ref @P.%P (%P.e16) = temporary %.loc19_1.5, %.loc19_1.11 [symbolic = %.loc19_1.15 (constants.%.801)]
// CHECK:STDOUT:     %.loc19_1.13: @P.%P (%P.e16) = acquire_value %.loc19_1.12 [symbolic = %P.val (constants.%P.val.a00)]
// CHECK:STDOUT:     %Neither: @P.%P (%P.e16) = alias_binding Neither, %.loc19_1.13 [symbolic = %P.val (constants.%P.val.a00)]
// CHECK:STDOUT:     complete_type_witness = %complete_type.loc19_1.1
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%P.e16
// CHECK:STDOUT:     .T = <poisoned>
// CHECK:STDOUT:     .Both = generated.%P.Both.decl
// CHECK:STDOUT:     .Neither = %Neither
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @P.Both(@P.%T.loc16_11.2: type) {
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0 [symbolic = %T (constants.%T.d9f)]
// CHECK:STDOUT:   %pattern_type.loc16_19.1: type = pattern_type %T [symbolic = %pattern_type.loc16_19.1 (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %_.param_patt.loc16_19.3: @P.Both.%pattern_type.loc16_19.1 (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %_.param_patt.loc16_19.3 (constants.%_.param_patt.79b9e1.1)]
// CHECK:STDOUT:   %_.patt.loc16_19.3: @P.Both.%pattern_type.loc16_19.1 (%pattern_type.e6836e.1) = wrapper_binding_pattern _, %_.param_patt.loc16_19.3 [symbolic = %_.patt.loc16_19.3 (constants.%_.patt.2a881a.1)]
// CHECK:STDOUT:   %P.loc16_19.1: type = class_type @P, @P(%T) [symbolic = %P.loc16_19.1 (constants.%P.e16)]
// CHECK:STDOUT:   %.loc16_19.9: Core.Form = init_form %P.loc16_19.1 [symbolic = %.loc16_19.9 (constants.%.ed6)]
// CHECK:STDOUT:   %pattern_type.loc16_19.2: type = pattern_type %P.loc16_19.1 [symbolic = %pattern_type.loc16_19.2 (constants.%pattern_type.2d5)]
// CHECK:STDOUT:   %return.param_patt.loc16_19.2: @P.Both.%pattern_type.loc16_19.2 (%pattern_type.2d5) = out_param_pattern [symbolic = %return.param_patt.loc16_19.2 (constants.%return.param_patt.73d)]
// CHECK:STDOUT:   %return.patt.loc16_19.2: @P.Both.%pattern_type.loc16_19.2 (%pattern_type.2d5) = return_slot_pattern %return.param_patt.loc16_19.2, %P.loc16_19.1 [symbolic = %return.patt.loc16_19.2 (constants.%return.patt.809)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc16_19.1: <witness> = require_complete_type %T [symbolic = %require_complete.loc16_19.1 (constants.%require_complete.4b70cb.1)]
// CHECK:STDOUT:   %require_complete.loc16_19.2: <witness> = require_complete_type %P.loc16_19.1 [symbolic = %require_complete.loc16_19.2 (constants.%require_complete.27e)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T, %T) [symbolic = %tuple.type (constants.%tuple.type.39d)]
// CHECK:STDOUT:   %.loc16_19.10: type = custom_layout_type {size=0, align=0, .Both@0: @P.Both.%tuple.type (%tuple.type.39d)} [symbolic = %.loc16_19.10 (constants.%.9275)]
// CHECK:STDOUT:   %uninit.loc16_19.2: @P.Both.%.loc16_19.10 (%.9275) = uninitialized_value [symbolic = %uninit.loc16_19.2 (constants.%uninit.01b)]
// CHECK:STDOUT:   %P.val: @P.Both.%P.loc16_19.1 (%P.e16) = struct_value (constants.%int_0.97a, %uninit.loc16_19.2) [symbolic = %P.val (constants.%P.val.3a0)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%_.param.loc16_19.1: @P.Both.%T (%T.d9f), %_.param.loc16_19.2: @P.Both.%T (%T.d9f)) -> out %return.param: @P.Both.%P.loc16_19.1 (%P.e16) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %.loc16_19.1: ref %u1 = class_element_access %return.param, element0
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:     %bound_method.loc16_19.1: <bound method> = bound_method %int_0, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:     %bound_method.loc16_19.2: <bound method> = bound_method %int_0, %specific_fn [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc16_19.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc16_19.2: init %u1 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc16_19.3: init %u1 to %.loc16_19.1 = in_place_init %.loc16_19.2 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc16_19.4: ref @P.Both.%.loc16_19.10 (%.9275) = class_element_access %return.param, element1
// CHECK:STDOUT:     %.loc16_19.5: ref @P.Both.%tuple.type (%tuple.type.39d) = class_element_access %.loc16_19.4, element0
// CHECK:STDOUT:     %.loc17_19.1: init @P.Both.%tuple.type (%tuple.type.39d) to %.loc16_19.5 = tuple_init (%_.param.loc16_19.1, %_.param.loc16_19.2)
// CHECK:STDOUT:     %uninit.loc16_19.1: @P.Both.%.loc16_19.10 (%.9275) = uninitialized_value [symbolic = %uninit.loc16_19.2 (constants.%uninit.01b)]
// CHECK:STDOUT:     %.loc16_19.6: init @P.Both.%.loc16_19.10 (%.9275) to %.loc16_19.4 = in_place_init %uninit.loc16_19.1 [symbolic = %uninit.loc16_19.2 (constants.%uninit.01b)]
// CHECK:STDOUT:     %.loc16_19.7: init @P.Both.%P.loc16_19.1 (%P.e16) to %return.param = class_init (%.loc16_19.3, %.loc16_19.6) [symbolic = %P.val (constants.%P.val.3a0)]
// CHECK:STDOUT:     %.loc16_19.8: init @P.Both.%P.loc16_19.1 (%P.e16) = update_init %.loc16_19.7, %.loc17_19.1
// CHECK:STDOUT:     %tuple.elem0: ref @P.Both.%T (%T.d9f) = tuple_access %.loc16_19.5, element0
// CHECK:STDOUT:     %.loc17_19.2: init @P.Both.%T (%T.d9f) to %tuple.elem0 = in_place_init %_.param.loc16_19.1
// CHECK:STDOUT:     %tuple.elem1: ref @P.Both.%T (%T.d9f) = tuple_access %.loc16_19.5, element1
// CHECK:STDOUT:     %.loc17_19.3: init @P.Both.%T (%T.d9f) to %tuple.elem1 = in_place_init %_.param.loc16_19.2
// CHECK:STDOUT:     return %.loc16_19.8 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Discard(%U.loc21_13.2: type) {
// CHECK:STDOUT:   %U.patt.loc21_13.2: %pattern_type.e48 = symbolic_binding_pattern U, 0 [symbolic = %U.patt.loc21_13.2 (constants.%U.patt.f66)]
// CHECK:STDOUT:   %U.loc21_13.1: type = symbolic_binding U, 0 [symbolic = %U.loc21_13.1 (constants.%U.d9f)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %U.loc21_13.1 [symbolic = %pattern_type (constants.%pattern_type.e6836e.4)]
// CHECK:STDOUT:   %_.param_patt.loc21_22.2: @Discard.%pattern_type (%pattern_type.e6836e.4) = value_param_pattern [symbolic = %_.param_patt.loc21_22.2 (constants.%_.param_patt.79b9e1.2)]
// CHECK:STDOUT:   %_.patt.loc21_22.2: @Discard.%pattern_type (%pattern_type.e6836e.4) = wrapper_binding_pattern _, %_.param_patt.loc21_22.2 [symbolic = %_.patt.loc21_22.2 (constants.%_.patt.2a881a.2)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %U.loc21_13.1 [symbolic = %require_complete (constants.%require_complete.4b70cb.2)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%_.param.loc21_22: @Discard.%U.loc21_13.1 (%U.d9f), %_.param.loc21_28: @Discard.%U.loc21_13.1 (%U.d9f)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Classify(%T.loc23_14.2: type) {
// CHECK:STDOUT:   %T.patt.loc23_14.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc23_14.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc23_14.1: type = symbolic_binding T, 0 [symbolic = %T.loc23_14.1 (constants.%T.d9f)]
// CHECK:STDOUT:   %P.loc23_28.1: type = class_type @P, @P(%T.loc23_14.1) [symbolic = %P.loc23_28.1 (constants.%P.e16)]
// CHECK:STDOUT:   %pattern_type.loc23: type = pattern_type %P.loc23_28.1 [symbolic = %pattern_type.loc23 (constants.%pattern_type.2d5)]
// CHECK:STDOUT:   %p.param_patt.loc23_23.2: @Classify.%pattern_type.loc23 (%pattern_type.2d5) = value_param_pattern [symbolic = %p.param_patt.loc23_23.2 (constants.%p.param_patt.d8e)]
// CHECK:STDOUT:   %p.patt.loc23_23.2: @Classify.%pattern_type.loc23 (%pattern_type.2d5) = wrapper_binding_pattern p, %p.param_patt.loc23_23.2 [symbolic = %p.patt.loc23_23.2 (constants.%p.patt.50d)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc23: <witness> = require_complete_type %P.loc23_28.1 [symbolic = %require_complete.loc23 (constants.%require_complete.27e)]
// CHECK:STDOUT:   %require_complete.loc25: <witness> = require_complete_type %T.loc23_14.1 [symbolic = %require_complete.loc25 (constants.%require_complete.4b70cb.1)]
// CHECK:STDOUT:   %pattern_type.loc25_17: type = pattern_type %T.loc23_14.1 [symbolic = %pattern_type.loc25_17 (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %a.patt.loc25_17.2: @Classify.%pattern_type.loc25_17 (%pattern_type.e6836e.1) = value_binding_pattern a [symbolic = %a.patt.loc25_17.2 (constants.%a.patt.c61)]
// CHECK:STDOUT:   %b.patt.loc25_23.2: @Classify.%pattern_type.loc25_17 (%pattern_type.e6836e.1) = value_binding_pattern b [symbolic = %b.patt.loc25_23.2 (constants.%b.patt.941)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T.loc23_14.1, %T.loc23_14.1) [symbolic = %tuple.type (constants.%tuple.type.39d)]
// CHECK:STDOUT:   %pattern_type.loc25_26: type = pattern_type %tuple.type [symbolic = %pattern_type.loc25_26 (constants.%pattern_type.5ea)]
// CHECK:STDOUT:   %.loc25_26.2: @Classify.%pattern_type.loc25_26 (%pattern_type.5ea) = tuple_pattern (%a.patt.loc25_17.2, %b.patt.loc25_23.2) [symbolic = %.loc25_26.2 (constants.%.d05)]
// CHECK:STDOUT:   %.loc25_28.11: type = custom_layout_type {size=0, align=0, .Both@0: @Classify.%tuple.type (%tuple.type.39d)} [symbolic = %.loc25_28.11 (constants.%.9275)]
// CHECK:STDOUT:   %Discard.specific_fn.loc26_7.2: <specific function> = specific_function constants.%Discard, @Discard(%T.loc23_14.1) [symbolic = %Discard.specific_fn.loc26_7.2 (constants.%Discard.specific_fn.c86)]
// CHECK:STDOUT:   %uninit: @Classify.%.loc25_28.11 (%.9275) = uninitialized_value [symbolic = %uninit (constants.%uninit.01b)]
// CHECK:STDOUT:   %P.val: @Classify.%P.loc23_28.1 (%P.e16) = struct_value (constants.%int_1.5c2, %uninit) [symbolic = %P.val (constants.%P.val.a00)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%p.param: @Classify.%P.loc23_28.1 (%P.e16)) -> out %return.param: %i32 {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %p.ref: @Classify.%P.loc23_28.1 (%P.e16) = name_ref p, %p
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %a.patt.loc25_17.1: @Classify.%pattern_type.loc25_17 (%pattern_type.e6836e.1) = value_binding_pattern a [symbolic = %a.patt.loc25_17.2 (constants.%a.patt.c61)]
// CHECK:STDOUT:       %b.patt.loc25_23.1: @Classify.%pattern_type.loc25_17 (%pattern_type.e6836e.1) = value_binding_pattern b [symbolic = %b.patt.loc25_23.2 (constants.%b.patt.941)]
// CHECK:STDOUT:       %.loc25_26.1: @Classify.%pattern_type.loc25_26 (%pattern_type.5ea) = tuple_pattern (%a.patt.loc25_17.1, %b.patt.loc25_23.1) [symbolic = %.loc25_26.2 (constants.%.d05)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %int_0.loc25: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0.loc25_28.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:     %bound_method.loc25_28.1: <bound method> = bound_method %int_0.loc25, %impl.elem0.loc25_28.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:     %specific_fn.loc25_28.1: <specific function> = specific_function %impl.elem0.loc25_28.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:     %bound_method.loc25_28.2: <bound method> = bound_method %int_0.loc25, %specific_fn.loc25_28.1 [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc25: init %u1 = call %bound_method.loc25_28.2(%int_0.loc25) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc25_28.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc25 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc25_28.2: %u1 = converted %int_0.loc25, %.loc25_28.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc25_28.3: ref %u1 = class_element_access %p.ref, element0
// CHECK:STDOUT:     %impl.elem0.loc25_28.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:     %bound_method.loc25_28.3: <bound method> = bound_method %.loc25_28.2, %impl.elem0.loc25_28.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.fd1]
// CHECK:STDOUT:     %specific_fn.loc25_28.2: <specific function> = specific_function %impl.elem0.loc25_28.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:     %bound_method.loc25_28.4: <bound method> = bound_method %.loc25_28.2, %specific_fn.loc25_28.2 [concrete = constants.%bound_method.c5d]
// CHECK:STDOUT:     %.loc25_28.4: %u1 = acquire_value %.loc25_28.3
// CHECK:STDOUT:     %UInt.as.EqWith.impl.Equal.call.loc25: init bool = call %bound_method.loc25_28.4(%.loc25_28.2, %.loc25_28.4)
// CHECK:STDOUT:     %.loc25_28.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc25
// CHECK:STDOUT:     %.loc25_28.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc25, %.loc25_28.5
// CHECK:STDOUT:     if %.loc25_28.6 br !match.case.then.loc25 else br !match.case.else.loc25
// CHECK:STDOUT:
// CHECK:STDOUT:   !match.case.then.loc25:
// CHECK:STDOUT:     %.loc25_28.7: ref @Classify.%.loc25_28.11 (%.9275) = class_element_access %p.ref, element1
// CHECK:STDOUT:     %.loc25_28.8: ref @Classify.%tuple.type (%tuple.type.39d) = class_element_access %.loc25_28.7, element0
// CHECK:STDOUT:     %tuple.elem0: ref @Classify.%T.loc23_14.1 (%T.d9f) = tuple_access %.loc25_28.8, element0
// CHECK:STDOUT:     %tuple.elem1: ref @Classify.%T.loc23_14.1 (%T.d9f) = tuple_access %.loc25_28.8, element1
// CHECK:STDOUT:     %.loc25_28.9: @Classify.%T.loc23_14.1 (%T.d9f) = acquire_value %tuple.elem0
// CHECK:STDOUT:     %T.ref.loc25_19: type = name_ref T, %T.loc23_14.2 [symbolic = %T.loc23_14.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %a: @Classify.%T.loc23_14.1 (%T.d9f) = wrapper_binding a, %.loc25_28.9
// CHECK:STDOUT:     %.loc25_28.10: @Classify.%T.loc23_14.1 (%T.d9f) = acquire_value %tuple.elem1
// CHECK:STDOUT:     %T.ref.loc25_25: type = name_ref T, %T.loc23_14.2 [symbolic = %T.loc23_14.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %b: @Classify.%T.loc23_14.1 (%T.d9f) = wrapper_binding b, %.loc25_28.10
// CHECK:STDOUT:     %Discard.ref: %Discard.type = name_ref Discard, file.%Discard.decl [concrete = constants.%Discard]
// CHECK:STDOUT:     %a.ref: @Classify.%T.loc23_14.1 (%T.d9f) = name_ref a, %a
// CHECK:STDOUT:     %b.ref: @Classify.%T.loc23_14.1 (%T.d9f) = name_ref b, %b
// CHECK:STDOUT:     %Discard.specific_fn.loc26_7.1: <specific function> = specific_function %Discard.ref, @Discard(constants.%T.d9f) [symbolic = %Discard.specific_fn.loc26_7.2 (constants.%Discard.specific_fn.c86)]
// CHECK:STDOUT:     %Discard.call: init %empty_tuple.type = call %Discard.specific_fn.loc26_7.1(%a.ref, %b.ref)
// CHECK:STDOUT:     %int_1.loc27: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem0.loc27: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:     %bound_method.loc27_15.1: <bound method> = bound_method %int_1.loc27, %impl.elem0.loc27 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:     %specific_fn.loc27: <specific function> = specific_function %impl.elem0.loc27, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:     %bound_method.loc27_15.2: <bound method> = bound_method %int_1.loc27, %specific_fn.loc27 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc27: init %i32 = call %bound_method.loc27_15.2(%int_1.loc27) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:     %.loc27: init %i32 = converted %int_1.loc27, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc27 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:     return %.loc27
// CHECK:STDOUT:
// CHECK:STDOUT:   !match.case.else.loc25:
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %expr_patt: @Classify.%pattern_type.loc23 (%pattern_type.2d5) = expr_pattern %Neither.ref [concrete] in {
// CHECK:STDOUT:         %.loc29_10.2: @Classify.%P.loc23_28.1 (%P.e16) = specific_constant @P.%Neither, @P(constants.%T.d9f) [symbolic = %P.val (constants.%P.val.a00)]
// CHECK:STDOUT:         %Neither.ref: @Classify.%P.loc23_28.1 (%P.e16) = name_ref Neither, %.loc29_10.2 [symbolic = %P.val (constants.%P.val.a00)]
// CHECK:STDOUT:       }
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc29_10.1: @Classify.%P.loc23_28.1 (%P.e16) = splice_block %Neither.ref [symbolic = %P.val (constants.%P.val.a00)] {
// CHECK:STDOUT:       %.loc29_10.2: @Classify.%P.loc23_28.1 (%P.e16) = specific_constant @P.%Neither, @P(constants.%T.d9f) [symbolic = %P.val (constants.%P.val.a00)]
// CHECK:STDOUT:       %Neither.ref: @Classify.%P.loc23_28.1 (%P.e16) = name_ref Neither, %.loc29_10.2 [symbolic = %P.val (constants.%P.val.a00)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %int_1.loc29: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem0.loc29_19.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:     %bound_method.loc29_19.1: <bound method> = bound_method %int_1.loc29, %impl.elem0.loc29_19.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:     %specific_fn.loc29_19.1: <specific function> = specific_function %impl.elem0.loc29_19.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:     %bound_method.loc29_19.2: <bound method> = bound_method %int_1.loc29, %specific_fn.loc29_19.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc29_19: init %u1 = call %bound_method.loc29_19.2(%int_1.loc29) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc29_19.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc29_19 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc29_19.2: %u1 = converted %int_1.loc29, %.loc29_19.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc29_19.3: ref %u1 = class_element_access %p.ref, element0
// CHECK:STDOUT:     %impl.elem0.loc29_19.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:     %bound_method.loc29_19.3: <bound method> = bound_method %.loc29_19.2, %impl.elem0.loc29_19.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:     %specific_fn.loc29_19.2: <specific function> = specific_function %impl.elem0.loc29_19.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:     %bound_method.loc29_19.4: <bound method> = bound_method %.loc29_19.2, %specific_fn.loc29_19.2 [concrete = constants.%bound_method.6e8]
// CHECK:STDOUT:     %.loc29_19.4: %u1 = acquire_value %.loc29_19.3
// CHECK:STDOUT:     %UInt.as.EqWith.impl.Equal.call.loc29: init bool = call %bound_method.loc29_19.4(%.loc29_19.2, %.loc29_19.4)
// CHECK:STDOUT:     %.loc29_19.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc29
// CHECK:STDOUT:     %.loc29_19.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc29, %.loc29_19.5
// CHECK:STDOUT:     if %.loc29_19.6 br !match.case.then.loc29 else br !match.case.else.loc29
// CHECK:STDOUT:
// CHECK:STDOUT:   !match.case.then.loc29:
// CHECK:STDOUT:     %int_0.loc29: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0.loc29_32: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:     %bound_method.loc29_32.1: <bound method> = bound_method %int_0.loc29, %impl.elem0.loc29_32 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:     %specific_fn.loc29_32: <specific function> = specific_function %impl.elem0.loc29_32, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:     %bound_method.loc29_32.2: <bound method> = bound_method %int_0.loc29, %specific_fn.loc29_32 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc29_32: init %i32 = call %bound_method.loc29_32.2(%int_0.loc29) [concrete = constants.%int_0.753]
// CHECK:STDOUT:     %.loc29_32: init %i32 = converted %int_0.loc29, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc29_32 [concrete = constants.%int_0.753]
// CHECK:STDOUT:     return %.loc29_32
// CHECK:STDOUT:
// CHECK:STDOUT:   !match.case.else.loc29:
// CHECK:STDOUT:     br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT:   !match.done:
// CHECK:STDOUT:     %int_1.loc32: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem1: %.325 = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:     %bound_method.loc32_10: <bound method> = bound_method %int_1.loc32, %impl.elem1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound]
// CHECK:STDOUT:     %Core.IntLiteral.as.Negate.impl.Op.call: init Core.IntLiteral = call %bound_method.loc32_10(%int_1.loc32) [concrete = constants.%int_-1.638]
// CHECK:STDOUT:     %impl.elem0.loc32: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:     %bound_method.loc32_12.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %impl.elem0.loc32 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.0c3]
// CHECK:STDOUT:     %specific_fn.loc32: <specific function> = specific_function %impl.elem0.loc32, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:     %bound_method.loc32_12.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %specific_fn.loc32 [concrete = constants.%bound_method.8ca]
// CHECK:STDOUT:     %.loc32_10.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call [concrete = constants.%int_-1.638]
// CHECK:STDOUT:     %.loc32_10.2: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call, %.loc32_10.1 [concrete = constants.%int_-1.638]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc32: init %i32 = call %bound_method.loc32_12.2(%.loc32_10.2) [concrete = constants.%int_-1.782]
// CHECK:STDOUT:     %.loc32_12: init %i32 = converted %Core.IntLiteral.as.Negate.impl.Op.call, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc32 [concrete = constants.%int_-1.782]
// CHECK:STDOUT:     return %.loc32_12
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call(%p.param: %P.6d4) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Classify.ref: %Classify.type = name_ref Classify, file.%Classify.decl [concrete = constants.%Classify]
// CHECK:STDOUT:   %p.ref: %P.6d4 = name_ref p, %p
// CHECK:STDOUT:   %Classify.specific_fn: <specific function> = specific_function %Classify.ref, @Classify(constants.%i32) [concrete = constants.%Classify.specific_fn]
// CHECK:STDOUT:   %Classify.call: init %i32 = call %Classify.specific_fn(%p.ref)
// CHECK:STDOUT:   return %Classify.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @P(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc16_11.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc16_11.1 => constants.%T.d9f
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e6836e.1
// CHECK:STDOUT:   %x.param_patt => constants.%x.param_patt.488
// CHECK:STDOUT:   %x.patt => constants.%x.patt.c5e
// CHECK:STDOUT:   %y.param_patt => constants.%y.param_patt.dea
// CHECK:STDOUT:   %y.patt => constants.%y.patt.86c
// CHECK:STDOUT:   %require_complete.loc17 => constants.%require_complete.4b70cb.1
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.39d
// CHECK:STDOUT:   %.loc19_1.14 => constants.%.9275
// CHECK:STDOUT:   %struct_type.discriminant.payload => constants.%struct_type.discriminant.payload.696
// CHECK:STDOUT:   %complete_type.loc19_1.2 => constants.%complete_type.ba8
// CHECK:STDOUT:   %P.Both.type => constants.%P.Both.type.835
// CHECK:STDOUT:   %P.Both => constants.%P.Both.e3c
// CHECK:STDOUT:   %P => constants.%P.e16
// CHECK:STDOUT:   %require_complete.loc19 => constants.%require_complete.27e
// CHECK:STDOUT:   %uninit.loc19_1.2 => constants.%uninit.01b
// CHECK:STDOUT:   %P.val => constants.%P.val.a00
// CHECK:STDOUT:   %.loc19_1.15 => constants.%.801
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @P.Both(constants.%T.d9f) {
// CHECK:STDOUT:   %T => constants.%T.d9f
// CHECK:STDOUT:   %pattern_type.loc16_19.1 => constants.%pattern_type.e6836e.1
// CHECK:STDOUT:   %_.param_patt.loc16_19.3 => constants.%_.param_patt.79b9e1.1
// CHECK:STDOUT:   %_.patt.loc16_19.3 => constants.%_.patt.2a881a.1
// CHECK:STDOUT:   %P.loc16_19.1 => constants.%P.e16
// CHECK:STDOUT:   %.loc16_19.9 => constants.%.ed6
// CHECK:STDOUT:   %pattern_type.loc16_19.2 => constants.%pattern_type.2d5
// CHECK:STDOUT:   %return.param_patt.loc16_19.2 => constants.%return.param_patt.73d
// CHECK:STDOUT:   %return.patt.loc16_19.2 => constants.%return.patt.809
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Discard(constants.%U.d9f) {
// CHECK:STDOUT:   %U.patt.loc21_13.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc21_13.1 => constants.%U.d9f
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e6836e.4
// CHECK:STDOUT:   %_.param_patt.loc21_22.2 => constants.%_.param_patt.79b9e1.2
// CHECK:STDOUT:   %_.patt.loc21_22.2 => constants.%_.patt.2a881a.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Classify(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc23_14.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc23_14.1 => constants.%T.d9f
// CHECK:STDOUT:   %P.loc23_28.1 => constants.%P.e16
// CHECK:STDOUT:   %pattern_type.loc23 => constants.%pattern_type.2d5
// CHECK:STDOUT:   %p.param_patt.loc23_23.2 => constants.%p.param_patt.d8e
// CHECK:STDOUT:   %p.patt.loc23_23.2 => constants.%p.patt.50d
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Discard(constants.%T.d9f) {
// CHECK:STDOUT:   %U.patt.loc21_13.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc21_13.1 => constants.%T.d9f
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.e6836e.1
// CHECK:STDOUT:   %_.param_patt.loc21_22.2 => constants.%_.param_patt.79b9e1.1
// CHECK:STDOUT:   %_.patt.loc21_22.2 => constants.%_.patt.2a881a.1
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%require_complete.4b70cb.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @P(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc16_11.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc16_11.1 => constants.%i32
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %x.param_patt => constants.%x.param_patt.051
// CHECK:STDOUT:   %x.patt => constants.%x.patt.0f7
// CHECK:STDOUT:   %y.param_patt => constants.%y.param_patt.665
// CHECK:STDOUT:   %y.patt => constants.%y.patt.e18
// CHECK:STDOUT:   %require_complete.loc17 => constants.%complete_type.f8a
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.35f
// CHECK:STDOUT:   %.loc19_1.14 => constants.%.434
// CHECK:STDOUT:   %struct_type.discriminant.payload => constants.%struct_type.discriminant.payload.6f3
// CHECK:STDOUT:   %complete_type.loc19_1.2 => constants.%complete_type.15f
// CHECK:STDOUT:   %P.Both.type => constants.%P.Both.type.a84
// CHECK:STDOUT:   %P.Both => constants.%P.Both.c61
// CHECK:STDOUT:   %P => constants.%P.6d4
// CHECK:STDOUT:   %require_complete.loc19 => constants.%complete_type.15f
// CHECK:STDOUT:   %uninit.loc19_1.2 => constants.%uninit.e1a
// CHECK:STDOUT:   %P.val => constants.%P.val.37c
// CHECK:STDOUT:   %.loc19_1.15 => constants.%.195
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Classify(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc23_14.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc23_14.1 => constants.%i32
// CHECK:STDOUT:   %P.loc23_28.1 => constants.%P.6d4
// CHECK:STDOUT:   %pattern_type.loc23 => constants.%pattern_type.94f
// CHECK:STDOUT:   %p.param_patt.loc23_23.2 => constants.%p.param_patt.983
// CHECK:STDOUT:   %p.patt.loc23_23.2 => constants.%p.patt.c20
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc23 => constants.%complete_type.15f
// CHECK:STDOUT:   %require_complete.loc25 => constants.%complete_type.f8a
// CHECK:STDOUT:   %pattern_type.loc25_17 => constants.%pattern_type.d94
// CHECK:STDOUT:   %a.patt.loc25_17.2 => constants.%a.patt.413
// CHECK:STDOUT:   %b.patt.loc25_23.2 => constants.%b.patt.094
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.35f
// CHECK:STDOUT:   %pattern_type.loc25_26 => constants.%pattern_type.354
// CHECK:STDOUT:   %.loc25_26.2 => constants.%.c1d
// CHECK:STDOUT:   %.loc25_28.11 => constants.%.434
// CHECK:STDOUT:   %Discard.specific_fn.loc26_7.2 => constants.%Discard.specific_fn.d81
// CHECK:STDOUT:   %uninit => constants.%uninit.e1a
// CHECK:STDOUT:   %P.val => constants.%P.val.37c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Discard(constants.%i32) {
// CHECK:STDOUT:   %U.patt.loc21_13.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc21_13.1 => constants.%i32
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %_.param_patt.loc21_22.2 => constants.%_.param_patt.477
// CHECK:STDOUT:   %_.patt.loc21_22.2 => constants.%_.patt.493
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.f8a
// CHECK:STDOUT: }
// CHECK:STDOUT:
