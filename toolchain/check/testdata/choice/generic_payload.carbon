// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/choice/generic_payload.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/choice/generic_payload.carbon

// Payload synthesis in generic choices (W5-S3b, fork/w5-s3/plan.md §2.2/§2.4):
// a symbolic payload type leaves the payload region's layout dependent at the
// definition — the `custom_layout_type` carries the zero-alignment sentinel —
// and monomorphization rebuilds it from the substituted field types by the
// max-of-fields rule (F-007k). Alternative constructors of a generic choice
// are themselves generic and resolve per specific. Matching is by
// discriminant here (`case` on constant alternatives plus `default`, the S1
// honesty minimum); payload destructuring on specifics is W5-S3c.

// --- optional.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
// The doc's shape (docs/design/sum_types.md): constructing and matching by
// discriminant. `Optional(i32)`'s payload region is 4 bytes ([4 x i8] in the
// lower golden): the single payload tuple `(i32,)`.
choice Optional(T: type) {
  Some(value: T),
  None
}

fn IsPresent(o: Optional(i32)) -> i32 {
  match (o) {
    case .None => { return 0; }
    default => { return 1; }
  }
}

fn Run() -> i32 {
  let n: Optional(i32) = Optional(i32).None;
  if (IsPresent(n) != 0) {
    return 1;
  }
  let s: Optional(i32) = Optional(i32).Some(42);
  return IsPresent(s) - 1;
}
//@dump-sem-ir-end

// --- destructure.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
// Payload destructuring on a CONCRETE specific became reachable at S3b — the
// parameterized alternative now has its table row, and `case .Some(v: i32)`
// resolves the payload tuple through `GetChoicePayloadInfo`'s
// specific-resolved reads (the S2c machinery under Option B) — so this
// minimal positive subfile pins the newly reachable surface. The full S3c
// scope — symbolic-payload destructuring inside a generic body, substituted
// binding conversions, imported pairs, and the sum_types.md example verbatim
// — stays S3c.
choice Opt(T: type) {
  Some(value: T),
  None
}

fn Get(o: Opt(i32)) -> i32 {
  match (o) {
    case .Some(v: i32) => { return v; }
    case .None => { return -1; }
  }
  // Unreachable: every arm returns.
  return -2;
}

fn Run() -> i32 {
  let s: Opt(i32) = Opt(i32).Some(42);
  return Get(s) - 42;
}
//@dump-sem-ir-end

// --- two_sizes.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
// Two specifics of one generic choice with different payload sizes (risk
// R-1's derived numbers): `Pair(i32)`'s payload tuple is `(i32, i32)` — 8
// bytes, align 4 — and `Pair(i64)`'s is `(i64, i64)` — 16 bytes, align 8. The
// two `custom_layout_type` constants must carry distinct, recomputed numbers;
// equal or zero-sized regions (a leaked sentinel) falsify the recompute.
choice Pair(T: type) {
  Both(x: T, y: T),
  Neither
}

fn Classify32(p: Pair(i32)) -> i32 {
  match (p) {
    case .Neither => { return 0; }
    default => { return 1; }
  }
}

fn Classify64(p: Pair(i64)) -> i32 {
  match (p) {
    case .Neither => { return 0; }
    default => { return 1; }
  }
}

// Both specifics' constructors called from one function: each resolves,
// checks, and lowers per specific (risk R-3's falsifier is the pair of
// specific function bodies in the lower golden).
fn Run() -> i32 {
  let a: Pair(i32) = Pair(i32).Both(1, 2);
  let b: Pair(i64) = Pair(i64).Both(3, 4);
  return Classify32(a) + Classify64(b) - 2;
}
//@dump-sem-ir-end

// --- mixed.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
// The mixed-alternative max-of-fields pin: one concrete-payload alternative
// beside one symbolic-payload alternative. Which alternative is largest flips
// between the two pinned specifics: in `M(i8)` the concrete `(i32,)` wins — 4
// bytes, align 4 — and in `M(i64)` the substituted `(i64, i64)` wins — 16
// bytes, align 8. The constant alternative `None` adds no payload field.
choice M(T: type) {
  Small(a: i32),
  Big(x: T, y: T),
  None
}

fn F8(m: M(i8)) -> i32 {
  match (m) {
    case .None => { return 0; }
    default => { return 1; }
  }
}

fn F64(m: M(i64)) -> i32 {
  match (m) {
    case .None => { return 0; }
    default => { return 1; }
  }
}

fn Run() -> i32 {
  let s: M(i8) = M(i8).Small(1);
  let b: M(i64) = M(i64).Big(3, 4);
  return F8(s) + F64(b) - 2;
}
//@dump-sem-ir-end

// --- concrete_payload_in_generic.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
// A generic choice whose payload types are all concrete: the layout is
// computable at the definition — no sentinel — and SF-6 validates `(i32,)`
// there, exactly as in a non-generic choice. The zero-payload `Empty()`
// alternative of a payload-carrying generic choice covers the payload field
// with an uninitialized value, as in the concrete mixed_payload_alternatives
// shape.
choice P(T: type) {
  Tag(n: i32),
  Empty(),
  None
}

fn F(p: P(bool)) -> i32 {
  match (p) {
    case .None => { return 0; }
    default => { return 1; }
  }
}

fn Run() -> i32 {
  let t: P(bool) = P(bool).Tag(7);
  let e: P(bool) = P(bool).Empty();
  return F(t) + F(e) - 2;
}
//@dump-sem-ir-end

// --- self_pointer.carbon
library "[[@TEST_NAME]]";

// A generic choice can hold a pointer to itself: a pointer is complete while
// the choice is being defined.
choice L(T: type) {
  Nil,
  Cons(head: T, tail: Self*)
}

fn Make(tail: L(i32)*) -> L(i32) { return L(i32).Cons(1, tail); }

// CHECK:STDOUT: --- optional.carbon = $optional.2
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen.e58: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.3ae: type = class_type @Optional, @Optional(%T.d9f) [symbolic]
// CHECK:STDOUT:   %pattern_type.e6836e.1: type = pattern_type %T.d9f [symbolic]
// CHECK:STDOUT:   %value.param_patt.6cd: %pattern_type.e6836e.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %value.patt.79a: %pattern_type.e6836e.1 = wrapper_binding_pattern value, %value.param_patt.6cd [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %require_complete.4b70cb.1: <witness> = require_complete_type %T.d9f [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.37b: <witness> = lookup_impl_witness %T.d9f, @Copy [symbolic]
// CHECK:STDOUT:   %tuple.type.54b: type = tuple_type (%T.d9f) [symbolic]
// CHECK:STDOUT:   %.43d: type = custom_layout_type {size=0, align=0, .Some@0: %tuple.type.54b} [symbolic]
// CHECK:STDOUT:   %struct_type.discriminant.payload.099: type = struct_type {.discriminant: %u1, .payload: %.43d} [symbolic]
// CHECK:STDOUT:   %complete_type.d0d: <witness> = complete_type_witness %struct_type.discriminant.payload.099 [symbolic]
// CHECK:STDOUT:   %struct_type.discriminant: type = struct_type {.discriminant: %u1} [concrete]
// CHECK:STDOUT:   %_.param_patt.79b: %pattern_type.e6836e.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %_.patt.2a8: %pattern_type.e6836e.1 = wrapper_binding_pattern _, %_.param_patt.79b [symbolic]
// CHECK:STDOUT:   %.b20: Core.Form = init_form %Optional.3ae [symbolic]
// CHECK:STDOUT:   %pattern_type.6da: type = pattern_type %Optional.3ae [symbolic]
// CHECK:STDOUT:   %return.param_patt.a29: %pattern_type.6da = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.052: %pattern_type.6da = return_slot_pattern %return.param_patt.a29, %Optional.3ae [symbolic]
// CHECK:STDOUT:   %Optional.Some.type.97e: type = fn_type @Optional.Some, @Optional(%T.d9f) [symbolic]
// CHECK:STDOUT:   %Optional.Some.a22: %Optional.Some.type.97e = struct_value () [symbolic]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %require_complete.69d: <witness> = require_complete_type %Optional.3ae [symbolic]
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
// CHECK:STDOUT:   %require_complete.21d: <witness> = require_complete_type %tuple.type.54b [symbolic]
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
// CHECK:STDOUT:   %uninit.548: %.43d = uninitialized_value [symbolic]
// CHECK:STDOUT:   %Optional.val.90e: %Optional.3ae = struct_value (%int_1.5c2, %uninit.548) [symbolic]
// CHECK:STDOUT:   %.f0b: ref %Optional.3ae = temporary invalid, %Optional.val.90e [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Optional.4ff: type = class_type @Optional, @Optional(%i32) [concrete]
// CHECK:STDOUT:   %pattern_type.9de: type = pattern_type %Optional.4ff [concrete]
// CHECK:STDOUT:   %o.param_patt: %pattern_type.9de = value_param_pattern [concrete]
// CHECK:STDOUT:   %o.patt: %pattern_type.9de = wrapper_binding_pattern o, %o.param_patt [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %IsPresent.type: type = fn_type @IsPresent [concrete]
// CHECK:STDOUT:   %IsPresent: %IsPresent.type = struct_value () [concrete]
// CHECK:STDOUT:   %value.param_patt.2ad: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %value.patt.f70: %pattern_type.d94 = wrapper_binding_pattern value, %value.param_patt.2ad [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.ece: type = custom_layout_type {size=4, align=4, .Some@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.023: type = struct_type {.discriminant: %u1, .payload: %.ece} [concrete]
// CHECK:STDOUT:   %complete_type.fa8: <witness> = complete_type_witness %struct_type.discriminant.payload.023 [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Optional.Some.type.431: type = fn_type @Optional.Some, @Optional(%i32) [concrete]
// CHECK:STDOUT:   %Optional.Some.948: %Optional.Some.type.431 = struct_value () [concrete]
// CHECK:STDOUT:   %uninit.96b: %.ece = uninitialized_value [concrete]
// CHECK:STDOUT:   %Optional.val.067: %Optional.4ff = struct_value (%int_1.5c2, %uninit.96b) [concrete]
// CHECK:STDOUT:   %.49f: ref %Optional.4ff = temporary invalid, %Optional.val.067 [concrete]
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
// CHECK:STDOUT:   %Run.type: type = fn_type @Run [concrete]
// CHECK:STDOUT:   %Run: %Run.type = struct_value () [concrete]
// CHECK:STDOUT:   %n.patt: %pattern_type.9de = value_binding_pattern n [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.2: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %T.51d: %ImplicitAs.type.7163d0.2 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.type.12e310.1: type = fn_type @Int.as.EqWith.impl.NotEqual.3, @Int.as.EqWith.impl.959(%N, %T.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.09be3b.1: %Int.as.EqWith.impl.NotEqual.type.12e310.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.type.12e310.2: type = fn_type @Int.as.EqWith.impl.NotEqual.4, @Int.as.EqWith.impl.959(%N, %T.51d) [symbolic]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.09be3b.2: %Int.as.EqWith.impl.NotEqual.type.12e310.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.413: <witness> = impl_witness imports.%EqWith.impl_witness_table.8be, @Int.as.EqWith.impl.959(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %EqWith.facet.2fa: %EqWith.type.a25 = facet_value %i32, (%EqWith.impl_witness.413) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.NotEqual.type.78c: type = fn_type @EqWith.WithSelf.NotEqual, @EqWith.WithSelf(Core.IntLiteral, %EqWith.facet.2fa) [concrete]
// CHECK:STDOUT:   %.c4f: type = fn_type_with_self_type %EqWith.WithSelf.NotEqual.type.78c, %EqWith.facet.2fa [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.type.98cfd1.1: type = fn_type @Int.as.EqWith.impl.NotEqual.4, @Int.as.EqWith.impl.959(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.a57c58.1: %Int.as.EqWith.impl.NotEqual.type.98cfd1.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.type.98cfd1.2: type = fn_type @Int.as.EqWith.impl.NotEqual.3, @Int.as.EqWith.impl.959(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.a57c58.2: %Int.as.EqWith.impl.NotEqual.type.98cfd1.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.specific_fn.68049d.1: <specific function> = specific_function %Int.as.EqWith.impl.NotEqual.a57c58.2, @Int.as.EqWith.impl.NotEqual.3(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.specific_fn.68049d.2: <specific function> = specific_function %Int.as.EqWith.impl.NotEqual.a57c58.1, @Int.as.EqWith.impl.NotEqual.4(%int_32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.9de = value_binding_pattern s [concrete]
// CHECK:STDOUT:   %int_42.20e: Core.IntLiteral = int_value 42 [concrete]
// CHECK:STDOUT:   %_.param_patt.477: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %_.patt.493: %pattern_type.d94 = wrapper_binding_pattern _, %_.param_patt.477 [concrete]
// CHECK:STDOUT:   %.4fe: Core.Form = init_form %Optional.4ff [concrete]
// CHECK:STDOUT:   %return.param_patt.cec: %pattern_type.9de = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.d42: %pattern_type.9de = return_slot_pattern %return.param_patt.cec, %Optional.4ff [concrete]
// CHECK:STDOUT:   %Optional.Some.specific_fn: <specific function> = specific_function %Optional.Some.948, @Optional.Some(%i32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8da: <bound method> = bound_method %int_42.20e, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.741: <bound method> = bound_method %int_42.20e, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_42.db5: %i32 = int_value 42 [concrete]
// CHECK:STDOUT:   %SubWith.type.4af: type = facet_type <@SubWith, @SubWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %U.51d: %ImplicitAs.type.7163d0.2 = symbolic_binding U, 1 [symbolic]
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
// CHECK:STDOUT:   %complete_type.625: <witness> = complete_type_witness %tuple.type.294 [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.6b5: @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op.type (%UInt.as.Copy.impl.Op.type.d31) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op (constants.%UInt.as.Copy.impl.Op.97e)]
// CHECK:STDOUT:   %Copy.impl_witness_table.bb0 = impl_witness_table (%Core.import_ref.6b5), @UInt.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT:   %Core.import_ref.6f5a: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5a), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.120 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.0cb: @Int.as.EqWith.impl.959.%Int.as.EqWith.impl.NotEqual.type.2 (%Int.as.EqWith.impl.NotEqual.type.12e310.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.EqWith.impl.959.%Int.as.EqWith.impl.NotEqual.2 (constants.%Int.as.EqWith.impl.NotEqual.09be3b.1)]
// CHECK:STDOUT:   %EqWith.impl_witness_table.8be = impl_witness_table (%Core.import_ref.120, %Core.import_ref.0cb), @Int.as.EqWith.impl.959 [concrete]
// CHECK:STDOUT:   %Core.NotEqual.7e1: @Int.as.EqWith.impl.959.%Int.as.EqWith.impl.NotEqual.type.1 (%Int.as.EqWith.impl.NotEqual.type.12e310.2) = import_ref Core//prelude/types/int, NotEqual, loaded [symbolic = @Int.as.EqWith.impl.959.%Int.as.EqWith.impl.NotEqual.1 (constants.%Int.as.EqWith.impl.NotEqual.09be3b.2)]
// CHECK:STDOUT:   %Core.import_ref.770450.2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.62c: @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.type.2 (%Int.as.SubWith.impl.Op.type.71af51.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.2 (constants.%Int.as.SubWith.impl.Op.e9451c.1)]
// CHECK:STDOUT:   %SubWith.impl_witness_table.cfe = impl_witness_table (%Core.import_ref.770450.2, %Core.import_ref.62c), @Int.as.SubWith.impl.393 [concrete]
// CHECK:STDOUT:   %Core.Op.21a: @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.type.1 (%Int.as.SubWith.impl.Op.type.71af51.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.1 (constants.%Int.as.SubWith.impl.Op.e9451c.2)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %Optional.Some.decl: @Optional.%Optional.Some.type (%Optional.Some.type.97e) = fn_decl @Optional.Some [symbolic = @Optional.%Optional.Some (constants.%Optional.Some.a22)] {
// CHECK:STDOUT:     %_.param_patt.loc7_26.1: @Optional.Some.%pattern_type.loc7_26.1 (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %_.param_patt.loc7_26.2 (constants.%_.param_patt.79b)]
// CHECK:STDOUT:     %_.patt.loc7_26.1: @Optional.Some.%pattern_type.loc7_26.1 (%pattern_type.e6836e.1) = wrapper_binding_pattern _, %_.param_patt.loc7_26.1 [symbolic = %_.patt.loc7_26.2 (constants.%_.patt.2a8)]
// CHECK:STDOUT:     %return.param_patt.loc7_26.1: @Optional.Some.%pattern_type.loc7_26.2 (%pattern_type.6da) = out_param_pattern [symbolic = %return.param_patt.loc7_26.2 (constants.%return.param_patt.a29)]
// CHECK:STDOUT:     %return.patt.loc7_26.1: @Optional.Some.%pattern_type.loc7_26.2 (%pattern_type.6da) = return_slot_pattern %return.param_patt.loc7_26.1, %Optional.loc7_26.2 [symbolic = %return.patt.loc7_26.2 (constants.%return.patt.052)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Optional.loc7_26.2: type = class_type @Optional, @Optional(constants.%T.d9f) [symbolic = %Optional.loc7_26.1 (constants.%Optional.3ae)]
// CHECK:STDOUT:     %.loc7_26.12: Core.Form = init_form %Optional.loc7_26.2 [symbolic = %.loc7_26.9 (constants.%.b20)]
// CHECK:STDOUT:     %_.param: @Optional.Some.%T (%T.d9f) = value_param call_param0
// CHECK:STDOUT:     %_: @Optional.Some.%T (%T.d9f) = wrapper_binding _, %_.param
// CHECK:STDOUT:     %return.param: ref @Optional.Some.%Optional.loc7_26.1 (%Optional.3ae) = out_param call_param1
// CHECK:STDOUT:     %return: ref @Optional.Some.%Optional.loc7_26.1 (%Optional.3ae) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Optional.decl: %Optional.type = class_decl @Optional [concrete = constants.%Optional.generic] {
// CHECK:STDOUT:     %T.patt.loc7_18.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc7_18.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc7_20.1: type = splice_block %.loc7_20.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %.loc7_20.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc7_18.2: type = symbolic_binding T, 0 [symbolic = %T.loc7_18.1 (constants.%T.d9f)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %IsPresent.decl: %IsPresent.type = fn_decl @IsPresent [concrete = constants.%IsPresent] {
// CHECK:STDOUT:     %o.param_patt: %pattern_type.9de = value_param_pattern [concrete = constants.%o.param_patt]
// CHECK:STDOUT:     %o.patt: %pattern_type.9de = wrapper_binding_pattern o, %o.param_patt [concrete = constants.%o.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc12_35 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc12_35: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc12_35: Core.Form = init_form %i32.loc12_35 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %o.param: %Optional.4ff = value_param call_param0
// CHECK:STDOUT:     %.loc12_29: type = splice_block %Optional [concrete = constants.%Optional.4ff] {
// CHECK:STDOUT:       %Optional.ref: %Optional.type = name_ref Optional, file.%Optional.decl [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %i32.loc12_26: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %Optional: type = class_type @Optional, @Optional(constants.%i32) [concrete = constants.%Optional.4ff]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %o: %Optional.4ff = wrapper_binding o, %o.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Run.decl: %Run.type = fn_decl @Run [concrete = constants.%Run] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc19 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc19: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc19: Core.Form = init_form %i32.loc19 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @Optional(%T.loc7_18.2: type) {
// CHECK:STDOUT:   %T.patt.loc7_18.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc7_18.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc7_18.1: type = symbolic_binding T, 0 [symbolic = %T.loc7_18.1 (constants.%T.d9f)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc7_18.1 [symbolic = %pattern_type (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %value.param_patt: @Optional.%pattern_type (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %value.param_patt (constants.%value.param_patt.6cd)]
// CHECK:STDOUT:   %value.patt: @Optional.%pattern_type (%pattern_type.e6836e.1) = wrapper_binding_pattern value, %value.param_patt [symbolic = %value.patt (constants.%value.patt.79a)]
// CHECK:STDOUT:   %require_complete.loc8: <witness> = require_complete_type %T.loc7_18.1 [symbolic = %require_complete.loc8 (constants.%require_complete.4b70cb.1)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T.loc7_18.1) [symbolic = %tuple.type (constants.%tuple.type.54b)]
// CHECK:STDOUT:   %.loc10_1.14: type = custom_layout_type {size=0, align=0, .Some@0: @Optional.%tuple.type (%tuple.type.54b)} [symbolic = %.loc10_1.14 (constants.%.43d)]
// CHECK:STDOUT:   %struct_type.discriminant.payload: type = struct_type {.discriminant: %u1, .payload: @Optional.%.loc10_1.14 (%.43d)} [symbolic = %struct_type.discriminant.payload (constants.%struct_type.discriminant.payload.099)]
// CHECK:STDOUT:   %complete_type.loc10_1.2: <witness> = complete_type_witness %struct_type.discriminant.payload [symbolic = %complete_type.loc10_1.2 (constants.%complete_type.d0d)]
// CHECK:STDOUT:   %Optional.Some.type: type = fn_type @Optional.Some, @Optional(%T.loc7_18.1) [symbolic = %Optional.Some.type (constants.%Optional.Some.type.97e)]
// CHECK:STDOUT:   %Optional.Some: @Optional.%Optional.Some.type (%Optional.Some.type.97e) = struct_value () [symbolic = %Optional.Some (constants.%Optional.Some.a22)]
// CHECK:STDOUT:   %Optional: type = class_type @Optional, @Optional(%T.loc7_18.1) [symbolic = %Optional (constants.%Optional.3ae)]
// CHECK:STDOUT:   %require_complete.loc10: <witness> = require_complete_type %Optional [symbolic = %require_complete.loc10 (constants.%require_complete.69d)]
// CHECK:STDOUT:   %uninit.loc10_1.2: @Optional.%.loc10_1.14 (%.43d) = uninitialized_value [symbolic = %uninit.loc10_1.2 (constants.%uninit.548)]
// CHECK:STDOUT:   %Optional.val: @Optional.%Optional (%Optional.3ae) = struct_value (constants.%int_1.5c2, %uninit.loc10_1.2) [symbolic = %Optional.val (constants.%Optional.val.90e)]
// CHECK:STDOUT:   %.loc10_1.15: ref @Optional.%Optional (%Optional.3ae) = temporary invalid, %Optional.val [symbolic = %.loc10_1.15 (constants.%.f0b)]
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     %value.param: @Optional.%T.loc7_18.1 (%T.d9f) = value_param call_param0
// CHECK:STDOUT:     %T.ref: type = name_ref T, %T.loc7_18.2 [symbolic = %T.loc7_18.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %value: @Optional.%T.loc7_18.1 (%T.d9f) = wrapper_binding value, %value.param
// CHECK:STDOUT:     %.loc10_1.1: type = custom_layout_type {size=0, align=0, .Some@0: %tuple.type.54b} [symbolic = %.loc10_1.14 (constants.%.43d)]
// CHECK:STDOUT:     %complete_type.loc10_1.1: <witness> = complete_type_witness constants.%struct_type.discriminant.payload.099 [symbolic = %complete_type.loc10_1.2 (constants.%complete_type.d0d)]
// CHECK:STDOUT:     %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem0.loc10_1.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:     %bound_method.loc10_1.1: <bound method> = bound_method %int_1, %impl.elem0.loc10_1.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:     %specific_fn.loc10_1.1: <specific function> = specific_function %impl.elem0.loc10_1.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:     %bound_method.loc10_1.2: <bound method> = bound_method %int_1, %specific_fn.loc10_1.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc10_1.2(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc10_1.2: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc10_1.3: %u1 = converted %int_1, %.loc10_1.2 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc10_1.4: %struct_type.discriminant = struct_literal (%.loc10_1.3) [concrete = constants.%struct]
// CHECK:STDOUT:     %impl.elem0.loc10_1.2: %.b74 = impl_witness_access constants.%Copy.impl_witness.dff, element0 [concrete = constants.%UInt.as.Copy.impl.Op.028]
// CHECK:STDOUT:     %bound_method.loc10_1.3: <bound method> = bound_method %.loc10_1.3, %impl.elem0.loc10_1.2 [concrete = constants.%UInt.as.Copy.impl.Op.bound]
// CHECK:STDOUT:     %specific_fn.loc10_1.2: <specific function> = specific_function %impl.elem0.loc10_1.2, @UInt.as.Copy.impl.Op(constants.%int_1.5b8) [concrete = constants.%UInt.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc10_1.4: <bound method> = bound_method %.loc10_1.3, %specific_fn.loc10_1.2 [concrete = constants.%bound_method.357]
// CHECK:STDOUT:     %UInt.as.Copy.impl.Op.call: init %u1 = call %bound_method.loc10_1.4(%.loc10_1.3) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc10_1.5: ref @Optional.%Optional (%Optional.3ae) = temporary_storage
// CHECK:STDOUT:     %.loc10_1.6: ref %u1 = class_element_access %.loc10_1.5, element0
// CHECK:STDOUT:     %.loc10_1.7: init %u1 to %.loc10_1.6 = in_place_init %UInt.as.Copy.impl.Op.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc10_1.8: ref @Optional.%.loc10_1.14 (%.43d) = class_element_access %.loc10_1.5, element1
// CHECK:STDOUT:     %uninit.loc10_1.1: @Optional.%.loc10_1.14 (%.43d) = uninitialized_value [symbolic = %uninit.loc10_1.2 (constants.%uninit.548)]
// CHECK:STDOUT:     %.loc10_1.9: init @Optional.%.loc10_1.14 (%.43d) to %.loc10_1.8 = in_place_init %uninit.loc10_1.1 [symbolic = %uninit.loc10_1.2 (constants.%uninit.548)]
// CHECK:STDOUT:     %.loc10_1.10: init @Optional.%Optional (%Optional.3ae) to %.loc10_1.5 = class_init (%.loc10_1.7, %.loc10_1.9) [symbolic = %Optional.val (constants.%Optional.val.90e)]
// CHECK:STDOUT:     %.loc10_1.11: init @Optional.%Optional (%Optional.3ae) = converted %.loc10_1.4, %.loc10_1.10 [symbolic = %Optional.val (constants.%Optional.val.90e)]
// CHECK:STDOUT:     %.loc10_1.12: ref @Optional.%Optional (%Optional.3ae) = temporary %.loc10_1.5, %.loc10_1.11 [symbolic = %.loc10_1.15 (constants.%.f0b)]
// CHECK:STDOUT:     %.loc10_1.13: @Optional.%Optional (%Optional.3ae) = acquire_value %.loc10_1.12 [symbolic = %Optional.val (constants.%Optional.val.90e)]
// CHECK:STDOUT:     %None: @Optional.%Optional (%Optional.3ae) = alias_binding None, %.loc10_1.13 [symbolic = %Optional.val (constants.%Optional.val.90e)]
// CHECK:STDOUT:     complete_type_witness = %complete_type.loc10_1.1
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%Optional.3ae
// CHECK:STDOUT:     .T = <poisoned>
// CHECK:STDOUT:     .Some = generated.%Optional.Some.decl
// CHECK:STDOUT:     .None = %None
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Optional.Some(@Optional.%T.loc7_18.2: type) {
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0 [symbolic = %T (constants.%T.d9f)]
// CHECK:STDOUT:   %pattern_type.loc7_26.1: type = pattern_type %T [symbolic = %pattern_type.loc7_26.1 (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %_.param_patt.loc7_26.2: @Optional.Some.%pattern_type.loc7_26.1 (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %_.param_patt.loc7_26.2 (constants.%_.param_patt.79b)]
// CHECK:STDOUT:   %_.patt.loc7_26.2: @Optional.Some.%pattern_type.loc7_26.1 (%pattern_type.e6836e.1) = wrapper_binding_pattern _, %_.param_patt.loc7_26.2 [symbolic = %_.patt.loc7_26.2 (constants.%_.patt.2a8)]
// CHECK:STDOUT:   %Optional.loc7_26.1: type = class_type @Optional, @Optional(%T) [symbolic = %Optional.loc7_26.1 (constants.%Optional.3ae)]
// CHECK:STDOUT:   %.loc7_26.9: Core.Form = init_form %Optional.loc7_26.1 [symbolic = %.loc7_26.9 (constants.%.b20)]
// CHECK:STDOUT:   %pattern_type.loc7_26.2: type = pattern_type %Optional.loc7_26.1 [symbolic = %pattern_type.loc7_26.2 (constants.%pattern_type.6da)]
// CHECK:STDOUT:   %return.param_patt.loc7_26.2: @Optional.Some.%pattern_type.loc7_26.2 (%pattern_type.6da) = out_param_pattern [symbolic = %return.param_patt.loc7_26.2 (constants.%return.param_patt.a29)]
// CHECK:STDOUT:   %return.patt.loc7_26.2: @Optional.Some.%pattern_type.loc7_26.2 (%pattern_type.6da) = return_slot_pattern %return.param_patt.loc7_26.2, %Optional.loc7_26.1 [symbolic = %return.patt.loc7_26.2 (constants.%return.patt.052)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc7_26.1: <witness> = require_complete_type %T [symbolic = %require_complete.loc7_26.1 (constants.%require_complete.4b70cb.1)]
// CHECK:STDOUT:   %require_complete.loc7_26.2: <witness> = require_complete_type %Optional.loc7_26.1 [symbolic = %require_complete.loc7_26.2 (constants.%require_complete.69d)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T) [symbolic = %tuple.type (constants.%tuple.type.54b)]
// CHECK:STDOUT:   %.loc7_26.10: type = custom_layout_type {size=0, align=0, .Some@0: @Optional.Some.%tuple.type (%tuple.type.54b)} [symbolic = %.loc7_26.10 (constants.%.43d)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.loc7_26.2: <witness> = lookup_impl_witness %T, @Copy [symbolic = %Copy.lookup_impl_witness.loc7_26.2 (constants.%Copy.lookup_impl_witness.37b)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %T, (%Copy.lookup_impl_witness.loc7_26.2) [symbolic = %Copy.facet (constants.%Copy.facet.b0f)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.d11)]
// CHECK:STDOUT:   %.loc7_26.11: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet [symbolic = %.loc7_26.11 (constants.%.f1c)]
// CHECK:STDOUT:   %impl.elem0.loc7_26.3: @Optional.Some.%.loc7_26.11 (%.f1c) = impl_witness_access %Copy.lookup_impl_witness.loc7_26.2, element0 [symbolic = %impl.elem0.loc7_26.3 (constants.%impl.elem0.989)]
// CHECK:STDOUT:   %specific_impl_fn.loc7_26.2: <specific function> = specific_impl_function %impl.elem0.loc7_26.3, @Copy.WithSelf.Op(%Copy.facet) [symbolic = %specific_impl_fn.loc7_26.2 (constants.%specific_impl_fn.8fe)]
// CHECK:STDOUT:   %require_complete.loc7_26.3: <witness> = require_complete_type %tuple.type [symbolic = %require_complete.loc7_26.3 (constants.%require_complete.21d)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%_.param: @Optional.Some.%T (%T.d9f)) -> out %return.param: @Optional.Some.%Optional.loc7_26.1 (%Optional.3ae) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %.loc7_26.1: ref %u1 = class_element_access %return.param, element0
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0.loc7_26.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:     %bound_method.loc7_26.1: <bound method> = bound_method %int_0, %impl.elem0.loc7_26.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0.loc7_26.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:     %bound_method.loc7_26.2: <bound method> = bound_method %int_0, %specific_fn [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc7_26.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc7_26.2: init %u1 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc7_26.3: init %u1 to %.loc7_26.1 = in_place_init %.loc7_26.2 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc7_26.4: ref @Optional.Some.%.loc7_26.10 (%.43d) = class_element_access %return.param, element1
// CHECK:STDOUT:     %.loc7_26.5: ref @Optional.Some.%tuple.type (%tuple.type.54b) = class_element_access %.loc7_26.4, element0
// CHECK:STDOUT:     %Copy.lookup_impl_witness.loc7_26.1: <witness> = lookup_impl_witness constants.%T.d9f, @Copy [symbolic = %Copy.lookup_impl_witness.loc7_26.2 (constants.%Copy.lookup_impl_witness.37b)]
// CHECK:STDOUT:     %impl.elem0.loc7_26.2: @Optional.Some.%.loc7_26.11 (%.f1c) = impl_witness_access %Copy.lookup_impl_witness.loc7_26.1, element0 [symbolic = %impl.elem0.loc7_26.3 (constants.%impl.elem0.989)]
// CHECK:STDOUT:     %bound_method.loc7_26.3: <bound method> = bound_method %_.param, %impl.elem0.loc7_26.2
// CHECK:STDOUT:     %specific_impl_fn.loc7_26.1: <specific function> = specific_impl_function %impl.elem0.loc7_26.2, @Copy.WithSelf.Op(constants.%Copy.facet.b0f) [symbolic = %specific_impl_fn.loc7_26.2 (constants.%specific_impl_fn.8fe)]
// CHECK:STDOUT:     %bound_method.loc7_26.4: <bound method> = bound_method %_.param, %specific_impl_fn.loc7_26.1
// CHECK:STDOUT:     %tuple.elem0: ref @Optional.Some.%T (%T.d9f) = tuple_access %.loc7_26.5, element0
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @Optional.Some.%T (%T.d9f) to %tuple.elem0 = call %bound_method.loc7_26.4(%_.param)
// CHECK:STDOUT:     %.loc8_17.1: @Optional.Some.%tuple.type (%tuple.type.54b) = tuple_literal (%Copy.WithSelf.Op.call)
// CHECK:STDOUT:     %.loc8_17.2: init @Optional.Some.%tuple.type (%tuple.type.54b) to %.loc7_26.5 = tuple_init (%Copy.WithSelf.Op.call)
// CHECK:STDOUT:     %.loc7_26.6: init @Optional.Some.%tuple.type (%tuple.type.54b) = converted %.loc8_17.1, %.loc8_17.2
// CHECK:STDOUT:     %.loc7_26.7: init @Optional.Some.%tuple.type (%tuple.type.54b) to %.loc7_26.5 = in_place_init %.loc7_26.6
// CHECK:STDOUT:     %.loc7_26.8: init @Optional.Some.%Optional.loc7_26.1 (%Optional.3ae) to %return.param = class_init (%.loc7_26.3, %.loc7_26.7)
// CHECK:STDOUT:     return %.loc7_26.8 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @IsPresent(%o.param: %Optional.4ff) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %o.ref: %Optional.4ff = name_ref o, %o
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.9de = expr_pattern %None.ref [concrete] in {
// CHECK:STDOUT:       %.loc14_10.2: %Optional.4ff = specific_constant @Optional.%None, @Optional(constants.%i32) [concrete = constants.%Optional.val.067]
// CHECK:STDOUT:       %None.ref: %Optional.4ff = name_ref None, %.loc14_10.2 [concrete = constants.%Optional.val.067]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc14_10.1: %Optional.4ff = splice_block %None.ref [concrete = constants.%Optional.val.067] {
// CHECK:STDOUT:     %.loc14_10.2: %Optional.4ff = specific_constant @Optional.%None, @Optional(constants.%i32) [concrete = constants.%Optional.val.067]
// CHECK:STDOUT:     %None.ref: %Optional.4ff = name_ref None, %.loc14_10.2 [concrete = constants.%Optional.val.067]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_1.loc14: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc14_16.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc14_16.1: <bound method> = bound_method %int_1.loc14, %impl.elem0.loc14_16.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc14_16.1: <specific function> = specific_function %impl.elem0.loc14_16.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc14_16.2: <bound method> = bound_method %int_1.loc14, %specific_fn.loc14_16.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14_16: init %u1 = call %bound_method.loc14_16.2(%int_1.loc14) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc14_16.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14_16 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc14_16.2: %u1 = converted %int_1.loc14, %.loc14_16.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc14_16.3: ref %u1 = class_element_access %o.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc14_16.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc14_16.3: <bound method> = bound_method %.loc14_16.2, %impl.elem0.loc14_16.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc14_16.2: <specific function> = specific_function %impl.elem0.loc14_16.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc14_16.4: <bound method> = bound_method %.loc14_16.2, %specific_fn.loc14_16.2 [concrete = constants.%bound_method.6e8]
// CHECK:STDOUT:   %.loc14_16.4: %u1 = acquire_value %.loc14_16.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc14_16.4(%.loc14_16.2, %.loc14_16.4)
// CHECK:STDOUT:   %.loc14_16.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc14_16.6: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc14_16.5
// CHECK:STDOUT:   if %.loc14_16.6 br !match.case.then else br !match.case.else
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc14_29: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc14_29.1: <bound method> = bound_method %int_0, %impl.elem0.loc14_29 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc14_29: <specific function> = specific_function %impl.elem0.loc14_29, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc14_29.2: <bound method> = bound_method %int_0, %specific_fn.loc14_29 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14_29: init %i32 = call %bound_method.loc14_29.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc14_29: init %i32 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14_29 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc14_29
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else:
// CHECK:STDOUT:   %int_1.loc15: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc15: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc15_26.1: <bound method> = bound_method %int_1.loc15, %impl.elem0.loc15 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc15: <specific function> = specific_function %impl.elem0.loc15, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc15_26.2: <bound method> = bound_method %int_1.loc15, %specific_fn.loc15 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15: init %i32 = call %bound_method.loc15_26.2(%int_1.loc15) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc15: init %i32 = converted %int_1.loc15, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   return %.loc15
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_1.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_1.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Optional.ref.loc20_26: %Optional.type = name_ref Optional, file.%Optional.decl [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %i32.loc20_35: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Optional.loc20_38: type = class_type @Optional, @Optional(constants.%i32) [concrete = constants.%Optional.4ff]
// CHECK:STDOUT:   %.loc20_39: %Optional.4ff = specific_constant @Optional.%None, @Optional(constants.%i32) [concrete = constants.%Optional.val.067]
// CHECK:STDOUT:   %None.ref: %Optional.4ff = name_ref None, %.loc20_39 [concrete = constants.%Optional.val.067]
// CHECK:STDOUT:   %.loc20_22: type = splice_block %Optional.loc20_22 [concrete = constants.%Optional.4ff] {
// CHECK:STDOUT:     %Optional.ref.loc20_10: %Optional.type = name_ref Optional, file.%Optional.decl [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %i32.loc20_19: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %Optional.loc20_22: type = class_type @Optional, @Optional(constants.%i32) [concrete = constants.%Optional.4ff]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %n: %Optional.4ff = wrapper_binding n, %None.ref
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %n.patt: %pattern_type.9de = value_binding_pattern n [concrete = constants.%n.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %IsPresent.ref.loc21: %IsPresent.type = name_ref IsPresent, file.%IsPresent.decl [concrete = constants.%IsPresent]
// CHECK:STDOUT:   %n.ref: %Optional.4ff = name_ref n, %n
// CHECK:STDOUT:   %IsPresent.call.loc21: init %i32 = call %IsPresent.ref.loc21(%n.ref)
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem1.loc21: %.c4f = impl_witness_access constants.%EqWith.impl_witness.413, element1 [concrete = constants.%Int.as.EqWith.impl.NotEqual.a57c58.2]
// CHECK:STDOUT:   %bound_method.loc21_20.1: <bound method> = bound_method %IsPresent.call.loc21, %impl.elem1.loc21
// CHECK:STDOUT:   %specific_fn.loc21_20: <specific function> = specific_function %impl.elem1.loc21, @Int.as.EqWith.impl.NotEqual.3(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.EqWith.impl.NotEqual.specific_fn.68049d.1]
// CHECK:STDOUT:   %bound_method.loc21_20.2: <bound method> = bound_method %IsPresent.call.loc21, %specific_fn.loc21_20
// CHECK:STDOUT:   %.loc21_18.1: %i32 = value_of_initializer %IsPresent.call.loc21
// CHECK:STDOUT:   %.loc21_18.2: %i32 = converted %IsPresent.call.loc21, %.loc21_18.1
// CHECK:STDOUT:   %.loc21_20: %Int.as.EqWith.impl.NotEqual.type.98cfd1.1 = specific_constant imports.%Core.NotEqual.7e1, @Int.as.EqWith.impl.959(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.EqWith.impl.NotEqual.a57c58.1]
// CHECK:STDOUT:   %NotEqual.ref: %Int.as.EqWith.impl.NotEqual.type.98cfd1.1 = name_ref NotEqual, %.loc21_20 [concrete = constants.%Int.as.EqWith.impl.NotEqual.a57c58.1]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.bound: <bound method> = bound_method %.loc21_18.2, %NotEqual.ref
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.specific_fn: <specific function> = specific_function %NotEqual.ref, @Int.as.EqWith.impl.NotEqual.4(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.EqWith.impl.NotEqual.specific_fn.68049d.2]
// CHECK:STDOUT:   %bound_method.loc21_20.3: <bound method> = bound_method %.loc21_18.2, %Int.as.EqWith.impl.NotEqual.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc21: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc21_23.1: <bound method> = bound_method %int_0, %impl.elem0.loc21 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc21_23: <specific function> = specific_function %impl.elem0.loc21, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc21_23.2: <bound method> = bound_method %int_0, %specific_fn.loc21_23 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21: init %i32 = call %bound_method.loc21_23.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc21_23.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc21_23.2: %i32 = converted %int_0, %.loc21_23.1 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.call: init bool = call %bound_method.loc21_20.3(%.loc21_18.2, %.loc21_23.2)
// CHECK:STDOUT:   %.loc21_24.1: bool = value_of_initializer %Int.as.EqWith.impl.NotEqual.call
// CHECK:STDOUT:   %.loc21_24.2: bool = converted %Int.as.EqWith.impl.NotEqual.call, %.loc21_24.1
// CHECK:STDOUT:   if %.loc21_24.2 br !if.then else br !if.else
// CHECK:STDOUT:
// CHECK:STDOUT: !if.then:
// CHECK:STDOUT:   %int_1.loc22: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc22: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc22_13.1: <bound method> = bound_method %int_1.loc22, %impl.elem0.loc22 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc22: <specific function> = specific_function %impl.elem0.loc22, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc22_13.2: <bound method> = bound_method %int_1.loc22, %specific_fn.loc22 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22: init %i32 = call %bound_method.loc22_13.2(%int_1.loc22) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc22: init %i32 = converted %int_1.loc22, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   return %.loc22
// CHECK:STDOUT:
// CHECK:STDOUT: !if.else:
// CHECK:STDOUT:   %Optional.ref.loc24_26: %Optional.type = name_ref Optional, file.%Optional.decl [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %i32.loc24_35: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Optional.loc24_38: type = class_type @Optional, @Optional(constants.%i32) [concrete = constants.%Optional.4ff]
// CHECK:STDOUT:   %.loc24_39: %Optional.Some.type.431 = specific_constant generated.%Optional.Some.decl, @Optional(constants.%i32) [concrete = constants.%Optional.Some.948]
// CHECK:STDOUT:   %Some.ref: %Optional.Some.type.431 = name_ref Some, %.loc24_39 [concrete = constants.%Optional.Some.948]
// CHECK:STDOUT:   %int_42: Core.IntLiteral = int_value 42 [concrete = constants.%int_42.20e]
// CHECK:STDOUT:   %Optional.Some.specific_fn: <specific function> = specific_function %Some.ref, @Optional.Some(constants.%i32) [concrete = constants.%Optional.Some.specific_fn]
// CHECK:STDOUT:   %.loc24_47.1: ref %Optional.4ff = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc24: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc24_45.1: <bound method> = bound_method %int_42, %impl.elem0.loc24 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8da]
// CHECK:STDOUT:   %specific_fn.loc24: <specific function> = specific_function %impl.elem0.loc24, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc24_45.2: <bound method> = bound_method %int_42, %specific_fn.loc24 [concrete = constants.%bound_method.741]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc24: init %i32 = call %bound_method.loc24_45.2(%int_42) [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %.loc24_45.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc24 [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %.loc24_45.2: %i32 = converted %int_42, %.loc24_45.1 [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %Optional.Some.call: init %Optional.4ff to %.loc24_47.1 = call %Optional.Some.specific_fn(%.loc24_45.2)
// CHECK:STDOUT:   %.loc24_47.2: ref %Optional.4ff = temporary %.loc24_47.1, %Optional.Some.call
// CHECK:STDOUT:   %.loc24_47.3: %Optional.4ff = acquire_value %.loc24_47.2
// CHECK:STDOUT:   %.loc24_22: type = splice_block %Optional.loc24_22 [concrete = constants.%Optional.4ff] {
// CHECK:STDOUT:     %Optional.ref.loc24_10: %Optional.type = name_ref Optional, file.%Optional.decl [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %i32.loc24_19: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %Optional.loc24_22: type = class_type @Optional, @Optional(constants.%i32) [concrete = constants.%Optional.4ff]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %s: %Optional.4ff = wrapper_binding s, %.loc24_47.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %s.patt: %pattern_type.9de = value_binding_pattern s [concrete = constants.%s.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %IsPresent.ref.loc25: %IsPresent.type = name_ref IsPresent, file.%IsPresent.decl [concrete = constants.%IsPresent]
// CHECK:STDOUT:   %s.ref: %Optional.4ff = name_ref s, %s
// CHECK:STDOUT:   %IsPresent.call.loc25: init %i32 = call %IsPresent.ref.loc25(%s.ref)
// CHECK:STDOUT:   %int_1.loc25: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1.loc25: %.2e1 = impl_witness_access constants.%SubWith.impl_witness.ddd, element1 [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.2]
// CHECK:STDOUT:   %bound_method.loc25_23.1: <bound method> = bound_method %IsPresent.call.loc25, %impl.elem1.loc25
// CHECK:STDOUT:   %specific_fn.loc25_23: <specific function> = specific_function %impl.elem1.loc25, @Int.as.SubWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.specific_fn.ea7552.1]
// CHECK:STDOUT:   %bound_method.loc25_23.2: <bound method> = bound_method %IsPresent.call.loc25, %specific_fn.loc25_23
// CHECK:STDOUT:   %.loc25_21.1: %i32 = value_of_initializer %IsPresent.call.loc25
// CHECK:STDOUT:   %.loc25_21.2: %i32 = converted %IsPresent.call.loc25, %.loc25_21.1
// CHECK:STDOUT:   %.loc25_23: %Int.as.SubWith.impl.Op.type.1d0fca.1 = specific_constant imports.%Core.Op.21a, @Int.as.SubWith.impl.393(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.SubWith.impl.Op.type.1d0fca.1 = name_ref Op, %.loc25_23 [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.1]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.bound: <bound method> = bound_method %.loc25_21.2, %Op.ref
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.SubWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.specific_fn.ea7552.2]
// CHECK:STDOUT:   %bound_method.loc25_23.3: <bound method> = bound_method %.loc25_21.2, %Int.as.SubWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc25: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc25_25.1: <bound method> = bound_method %int_1.loc25, %impl.elem0.loc25 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc25_25: <specific function> = specific_function %impl.elem0.loc25, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc25_25.2: <bound method> = bound_method %int_1.loc25, %specific_fn.loc25_25 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc25: init %i32 = call %bound_method.loc25_25.2(%int_1.loc25) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc25_25.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc25 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc25_25.2: %i32 = converted %int_1.loc25, %.loc25_25.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.call: init %i32 = call %bound_method.loc25_23.3(%.loc25_21.2, %.loc25_25.2)
// CHECK:STDOUT:   return %Int.as.SubWith.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_47.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_47.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_47.3(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_47.4(%self.param: ref %.ece) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_47.5(%self.param: ref %struct_type.discriminant.payload.023) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc24_47.6(%self.param: ref %Optional.4ff) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Optional(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc7_18.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc7_18.1 => constants.%T.d9f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Optional.Some(constants.%T.d9f) {
// CHECK:STDOUT:   %T => constants.%T.d9f
// CHECK:STDOUT:   %pattern_type.loc7_26.1 => constants.%pattern_type.e6836e.1
// CHECK:STDOUT:   %_.param_patt.loc7_26.2 => constants.%_.param_patt.79b
// CHECK:STDOUT:   %_.patt.loc7_26.2 => constants.%_.patt.2a8
// CHECK:STDOUT:   %Optional.loc7_26.1 => constants.%Optional.3ae
// CHECK:STDOUT:   %.loc7_26.9 => constants.%.b20
// CHECK:STDOUT:   %pattern_type.loc7_26.2 => constants.%pattern_type.6da
// CHECK:STDOUT:   %return.param_patt.loc7_26.2 => constants.%return.param_patt.a29
// CHECK:STDOUT:   %return.patt.loc7_26.2 => constants.%return.patt.052
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Optional(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc7_18.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc7_18.1 => constants.%i32
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %value.param_patt => constants.%value.param_patt.2ad
// CHECK:STDOUT:   %value.patt => constants.%value.patt.f70
// CHECK:STDOUT:   %require_complete.loc8 => constants.%complete_type.f8a
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.294
// CHECK:STDOUT:   %.loc10_1.14 => constants.%.ece
// CHECK:STDOUT:   %struct_type.discriminant.payload => constants.%struct_type.discriminant.payload.023
// CHECK:STDOUT:   %complete_type.loc10_1.2 => constants.%complete_type.fa8
// CHECK:STDOUT:   %Optional.Some.type => constants.%Optional.Some.type.431
// CHECK:STDOUT:   %Optional.Some => constants.%Optional.Some.948
// CHECK:STDOUT:   %Optional => constants.%Optional.4ff
// CHECK:STDOUT:   %require_complete.loc10 => constants.%complete_type.fa8
// CHECK:STDOUT:   %uninit.loc10_1.2 => constants.%uninit.96b
// CHECK:STDOUT:   %Optional.val => constants.%Optional.val.067
// CHECK:STDOUT:   %.loc10_1.15 => constants.%.49f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Optional.Some(constants.%i32) {
// CHECK:STDOUT:   %T => constants.%i32
// CHECK:STDOUT:   %pattern_type.loc7_26.1 => constants.%pattern_type.d94
// CHECK:STDOUT:   %_.param_patt.loc7_26.2 => constants.%_.param_patt.477
// CHECK:STDOUT:   %_.patt.loc7_26.2 => constants.%_.patt.493
// CHECK:STDOUT:   %Optional.loc7_26.1 => constants.%Optional.4ff
// CHECK:STDOUT:   %.loc7_26.9 => constants.%.4fe
// CHECK:STDOUT:   %pattern_type.loc7_26.2 => constants.%pattern_type.9de
// CHECK:STDOUT:   %return.param_patt.loc7_26.2 => constants.%return.param_patt.cec
// CHECK:STDOUT:   %return.patt.loc7_26.2 => constants.%return.patt.d42
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc7_26.1 => constants.%complete_type.f8a
// CHECK:STDOUT:   %require_complete.loc7_26.2 => constants.%complete_type.fa8
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.294
// CHECK:STDOUT:   %.loc7_26.10 => constants.%.ece
// CHECK:STDOUT:   %Copy.lookup_impl_witness.loc7_26.2 => constants.%Copy.impl_witness.2b9
// CHECK:STDOUT:   %Copy.facet => constants.%Copy.facet.35a
// CHECK:STDOUT:   %Copy.WithSelf.Op.type => constants.%Copy.WithSelf.Op.type.0a9
// CHECK:STDOUT:   %.loc7_26.11 => constants.%.14c
// CHECK:STDOUT:   %impl.elem0.loc7_26.3 => constants.%Int.as.Copy.impl.Op.429
// CHECK:STDOUT:   %specific_impl_fn.loc7_26.2 => constants.%Int.as.Copy.impl.Op.specific_fn
// CHECK:STDOUT:   %require_complete.loc7_26.3 => constants.%complete_type.625
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- destructure.carbon = $destructure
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
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.37b: <witness> = lookup_impl_witness %T.d9f, @Copy [symbolic]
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
// CHECK:STDOUT:   %require_complete.21d: <witness> = require_complete_type %tuple.type.54b [symbolic]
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
// CHECK:STDOUT:   %uninit.548: %.43d = uninitialized_value [symbolic]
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
// CHECK:STDOUT:   %Get.type: type = fn_type @Get [concrete]
// CHECK:STDOUT:   %Get: %Get.type = struct_value () [concrete]
// CHECK:STDOUT:   %value.param_patt.2ad: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %value.patt.f70: %pattern_type.d94 = wrapper_binding_pattern value, %value.param_patt.2ad [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.ece: type = custom_layout_type {size=4, align=4, .Some@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.023: type = struct_type {.discriminant: %u1, .payload: %.ece} [concrete]
// CHECK:STDOUT:   %complete_type.fa8: <witness> = complete_type_witness %struct_type.discriminant.payload.023 [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Opt.Some.type.dcb: type = fn_type @Opt.Some, @Opt(%i32) [concrete]
// CHECK:STDOUT:   %Opt.Some.639: %Opt.Some.type.dcb = struct_value () [concrete]
// CHECK:STDOUT:   %uninit.96b: %.ece = uninitialized_value [concrete]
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
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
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
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d40: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet.d40 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.0c3: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.8ca: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_-1.782: %i32 = int_value -1 [concrete]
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
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8da: <bound method> = bound_method %int_42.20e, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.741: <bound method> = bound_method %int_42.20e, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_42.db5: %i32 = int_value 42 [concrete]
// CHECK:STDOUT:   %SubWith.type.4af: type = facet_type <@SubWith, @SubWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.2: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %U.51d: %ImplicitAs.type.7163d0.2 = symbolic_binding U, 1 [symbolic]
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
// CHECK:STDOUT:   %complete_type.625: <witness> = complete_type_witness %tuple.type.294 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.6b5: @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op.type (%UInt.as.Copy.impl.Op.type.d31) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op (constants.%UInt.as.Copy.impl.Op.97e)]
// CHECK:STDOUT:   %Copy.impl_witness_table.bb0 = impl_witness_table (%Core.import_ref.6b5), @UInt.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT:   %Core.import_ref.abd = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9009: %Core.IntLiteral.as.Negate.impl.Op.type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %Negate.impl_witness_table = impl_witness_table (%Core.import_ref.abd, %Core.import_ref.9009), @Core.IntLiteral.as.Negate.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.6f5a: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5a), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.770450.2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.62c: @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.type.2 (%Int.as.SubWith.impl.Op.type.71af51.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.2 (constants.%Int.as.SubWith.impl.Op.e9451c.1)]
// CHECK:STDOUT:   %SubWith.impl_witness_table.cfe = impl_witness_table (%Core.import_ref.770450.2, %Core.import_ref.62c), @Int.as.SubWith.impl.393 [concrete]
// CHECK:STDOUT:   %Core.Op.21a: @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.type.1 (%Int.as.SubWith.impl.Op.type.71af51.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.1 (constants.%Int.as.SubWith.impl.Op.e9451c.2)]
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
// CHECK:STDOUT:     %.loc12_21.12: Core.Form = init_form %Opt.loc12_21.2 [symbolic = %.loc12_21.9 (constants.%.309)]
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
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %.loc12_15.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc12_13.2: type = symbolic_binding T, 0 [symbolic = %T.loc12_13.1 (constants.%T.d9f)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Get.decl: %Get.type = fn_decl @Get [concrete = constants.%Get] {
// CHECK:STDOUT:     %o.param_patt: %pattern_type.52f = value_param_pattern [concrete = constants.%o.param_patt]
// CHECK:STDOUT:     %o.patt: %pattern_type.52f = wrapper_binding_pattern o, %o.param_patt [concrete = constants.%o.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc17_24 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc17_24: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc17_24: Core.Form = init_form %i32.loc17_24 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %o.param: %Opt.90b = value_param call_param0
// CHECK:STDOUT:     %.loc17_18: type = splice_block %Opt [concrete = constants.%Opt.90b] {
// CHECK:STDOUT:       %Opt.ref: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:       %i32.loc17_15: type = type_literal constants.%i32 [concrete = constants.%i32]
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
// CHECK:STDOUT:   %Copy.lookup_impl_witness.loc12_21.2: <witness> = lookup_impl_witness %T, @Copy [symbolic = %Copy.lookup_impl_witness.loc12_21.2 (constants.%Copy.lookup_impl_witness.37b)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %T, (%Copy.lookup_impl_witness.loc12_21.2) [symbolic = %Copy.facet (constants.%Copy.facet.b0f)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.d11)]
// CHECK:STDOUT:   %.loc12_21.11: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet [symbolic = %.loc12_21.11 (constants.%.f1c)]
// CHECK:STDOUT:   %impl.elem0.loc12_21.3: @Opt.Some.%.loc12_21.11 (%.f1c) = impl_witness_access %Copy.lookup_impl_witness.loc12_21.2, element0 [symbolic = %impl.elem0.loc12_21.3 (constants.%impl.elem0.989)]
// CHECK:STDOUT:   %specific_impl_fn.loc12_21.2: <specific function> = specific_impl_function %impl.elem0.loc12_21.3, @Copy.WithSelf.Op(%Copy.facet) [symbolic = %specific_impl_fn.loc12_21.2 (constants.%specific_impl_fn.8fe)]
// CHECK:STDOUT:   %require_complete.loc12_21.3: <witness> = require_complete_type %tuple.type [symbolic = %require_complete.loc12_21.3 (constants.%require_complete.21d)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%_.param: @Opt.Some.%T (%T.d9f)) -> out %return.param: @Opt.Some.%Opt.loc12_21.1 (%Opt.bb7) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %.loc12_21.1: ref %u1 = class_element_access %return.param, element0
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0.loc12_21.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:     %bound_method.loc12_21.1: <bound method> = bound_method %int_0, %impl.elem0.loc12_21.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0.loc12_21.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:     %bound_method.loc12_21.2: <bound method> = bound_method %int_0, %specific_fn [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc12_21.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc12_21.2: init %u1 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc12_21.3: init %u1 to %.loc12_21.1 = in_place_init %.loc12_21.2 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc12_21.4: ref @Opt.Some.%.loc12_21.10 (%.43d) = class_element_access %return.param, element1
// CHECK:STDOUT:     %.loc12_21.5: ref @Opt.Some.%tuple.type (%tuple.type.54b) = class_element_access %.loc12_21.4, element0
// CHECK:STDOUT:     %Copy.lookup_impl_witness.loc12_21.1: <witness> = lookup_impl_witness constants.%T.d9f, @Copy [symbolic = %Copy.lookup_impl_witness.loc12_21.2 (constants.%Copy.lookup_impl_witness.37b)]
// CHECK:STDOUT:     %impl.elem0.loc12_21.2: @Opt.Some.%.loc12_21.11 (%.f1c) = impl_witness_access %Copy.lookup_impl_witness.loc12_21.1, element0 [symbolic = %impl.elem0.loc12_21.3 (constants.%impl.elem0.989)]
// CHECK:STDOUT:     %bound_method.loc12_21.3: <bound method> = bound_method %_.param, %impl.elem0.loc12_21.2
// CHECK:STDOUT:     %specific_impl_fn.loc12_21.1: <specific function> = specific_impl_function %impl.elem0.loc12_21.2, @Copy.WithSelf.Op(constants.%Copy.facet.b0f) [symbolic = %specific_impl_fn.loc12_21.2 (constants.%specific_impl_fn.8fe)]
// CHECK:STDOUT:     %bound_method.loc12_21.4: <bound method> = bound_method %_.param, %specific_impl_fn.loc12_21.1
// CHECK:STDOUT:     %tuple.elem0: ref @Opt.Some.%T (%T.d9f) = tuple_access %.loc12_21.5, element0
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @Opt.Some.%T (%T.d9f) to %tuple.elem0 = call %bound_method.loc12_21.4(%_.param)
// CHECK:STDOUT:     %.loc13_17.1: @Opt.Some.%tuple.type (%tuple.type.54b) = tuple_literal (%Copy.WithSelf.Op.call)
// CHECK:STDOUT:     %.loc13_17.2: init @Opt.Some.%tuple.type (%tuple.type.54b) to %.loc12_21.5 = tuple_init (%Copy.WithSelf.Op.call)
// CHECK:STDOUT:     %.loc12_21.6: init @Opt.Some.%tuple.type (%tuple.type.54b) = converted %.loc13_17.1, %.loc13_17.2
// CHECK:STDOUT:     %.loc12_21.7: init @Opt.Some.%tuple.type (%tuple.type.54b) to %.loc12_21.5 = in_place_init %.loc12_21.6
// CHECK:STDOUT:     %.loc12_21.8: init @Opt.Some.%Opt.loc12_21.1 (%Opt.bb7) to %return.param = class_init (%.loc12_21.3, %.loc12_21.7)
// CHECK:STDOUT:     return %.loc12_21.8 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Get(%o.param: %Opt.90b) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %o.ref: %Opt.90b = name_ref o, %o
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %v.patt: %pattern_type.d94 = value_binding_pattern v [concrete = constants.%v.patt]
// CHECK:STDOUT:     %.loc19_17: %pattern_type.6e0 = tuple_pattern (%v.patt) [concrete = constants.%.d4d]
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
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %.loc19_24.8, element0
// CHECK:STDOUT:   %.loc19_24.9: %i32 = acquire_value %tuple.elem0
// CHECK:STDOUT:   %i32.loc19: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %v: %i32 = wrapper_binding v, %.loc19_24.9
// CHECK:STDOUT:   %v.ref: %i32 = name_ref v, %v
// CHECK:STDOUT:   %impl.elem0.loc19_36: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc19_36.1: <bound method> = bound_method %v.ref, %impl.elem0.loc19_36
// CHECK:STDOUT:   %specific_fn.loc19_36: <specific function> = specific_function %impl.elem0.loc19_36, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc19_36.2: <bound method> = bound_method %v.ref, %specific_fn.loc19_36
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc19_36.2(%v.ref)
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
// CHECK:STDOUT:   %impl.elem1: %.325 = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %bound_method.loc20_28: <bound method> = bound_method %int_1.loc20_29, %impl.elem1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound.619]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.call: init Core.IntLiteral = call %bound_method.loc20_28(%int_1.loc20_29) [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %impl.elem0.loc20_30: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc20_30.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %impl.elem0.loc20_30 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.0c3]
// CHECK:STDOUT:   %specific_fn.loc20_30: <specific function> = specific_function %impl.elem0.loc20_30, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc20_30.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %specific_fn.loc20_30 [concrete = constants.%bound_method.8ca]
// CHECK:STDOUT:   %.loc20_28.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %.loc20_28.2: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call, %.loc20_28.1 [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20_30: init %i32 = call %bound_method.loc20_30.2(%.loc20_28.2) [concrete = constants.%int_-1.782]
// CHECK:STDOUT:   %.loc20_30: init %i32 = converted %Core.IntLiteral.as.Negate.impl.Op.call, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20_30 [concrete = constants.%int_-1.782]
// CHECK:STDOUT:   return %.loc20_30
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc20:
// CHECK:STDOUT:   br !match.case.then.loc20
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_1.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc15_1.2(%self.param: ref %i32) = "no_op";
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
// CHECK:STDOUT:   %Get.ref: %Get.type = name_ref Get, file.%Get.decl [concrete = constants.%Get]
// CHECK:STDOUT:   %s.ref: %Opt.90b = name_ref s, %s
// CHECK:STDOUT:   %Get.call: init %i32 = call %Get.ref(%s.ref)
// CHECK:STDOUT:   %int_42.loc28: Core.IntLiteral = int_value 42 [concrete = constants.%int_42.20e]
// CHECK:STDOUT:   %impl.elem1: %.2e1 = impl_witness_access constants.%SubWith.impl_witness.ddd, element1 [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.2]
// CHECK:STDOUT:   %bound_method.loc28_17.1: <bound method> = bound_method %Get.call, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc28_17: <specific function> = specific_function %impl.elem1, @Int.as.SubWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.specific_fn.ea7552.1]
// CHECK:STDOUT:   %bound_method.loc28_17.2: <bound method> = bound_method %Get.call, %specific_fn.loc28_17
// CHECK:STDOUT:   %.loc28_15.1: %i32 = value_of_initializer %Get.call
// CHECK:STDOUT:   %.loc28_15.2: %i32 = converted %Get.call, %.loc28_15.1
// CHECK:STDOUT:   %.loc28_17: %Int.as.SubWith.impl.Op.type.1d0fca.1 = specific_constant imports.%Core.Op.21a, @Int.as.SubWith.impl.393(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.SubWith.impl.Op.type.1d0fca.1 = name_ref Op, %.loc28_17 [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.1]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.bound: <bound method> = bound_method %.loc28_15.2, %Op.ref
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.SubWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.specific_fn.ea7552.2]
// CHECK:STDOUT:   %bound_method.loc28_17.3: <bound method> = bound_method %.loc28_15.2, %Int.as.SubWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc28: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc28_19.1: <bound method> = bound_method %int_42.loc28, %impl.elem0.loc28 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8da]
// CHECK:STDOUT:   %specific_fn.loc28_19: <specific function> = specific_function %impl.elem0.loc28, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc28_19.2: <bound method> = bound_method %int_42.loc28, %specific_fn.loc28_19 [concrete = constants.%bound_method.741]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc28: init %i32 = call %bound_method.loc28_19.2(%int_42.loc28) [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %.loc28_19.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc28 [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %.loc28_19.2: %i32 = converted %int_42.loc28, %.loc28_19.1 [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.call: init %i32 = call %bound_method.loc28_17.3(%.loc28_15.2, %.loc28_19.2)
// CHECK:STDOUT:   return %Int.as.SubWith.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_37.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_37.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_37.3(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_37.4(%self.param: ref %.ece) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_37.5(%self.param: ref %struct_type.discriminant.payload.023) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc27_37.6(%self.param: ref %Opt.90b) = "no_op";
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
// CHECK:STDOUT:   %Copy.lookup_impl_witness.loc12_21.2 => constants.%Copy.impl_witness.2b9
// CHECK:STDOUT:   %Copy.facet => constants.%Copy.facet.35a
// CHECK:STDOUT:   %Copy.WithSelf.Op.type => constants.%Copy.WithSelf.Op.type.0a9
// CHECK:STDOUT:   %.loc12_21.11 => constants.%.14c
// CHECK:STDOUT:   %impl.elem0.loc12_21.3 => constants.%Int.as.Copy.impl.Op.429
// CHECK:STDOUT:   %specific_impl_fn.loc12_21.2 => constants.%Int.as.Copy.impl.Op.specific_fn
// CHECK:STDOUT:   %require_complete.loc12_21.3 => constants.%complete_type.625
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- two_sizes.carbon = $two_sizes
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
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.37b: <witness> = lookup_impl_witness %T.d9f, @Copy [symbolic]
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
// CHECK:STDOUT:   %Classify32.type: type = fn_type @Classify32 [concrete]
// CHECK:STDOUT:   %Classify32: %Classify32.type = struct_value () [concrete]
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
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Pair.Both.type.10a: type = fn_type @Pair.Both, @Pair(%i32) [concrete]
// CHECK:STDOUT:   %Pair.Both.8d2: %Pair.Both.type.10a = struct_value () [concrete]
// CHECK:STDOUT:   %uninit.e1a: %.434 = uninitialized_value [concrete]
// CHECK:STDOUT:   %Pair.val.352: %Pair.e6e = struct_value (%int_1.5c2, %uninit.e1a) [concrete]
// CHECK:STDOUT:   %.252: ref %Pair.e6e = temporary invalid, %Pair.val.352 [concrete]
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
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %Pair.e38: type = class_type @Pair, @Pair(%i64) [concrete]
// CHECK:STDOUT:   %pattern_type.6b2: type = pattern_type %Pair.e38 [concrete]
// CHECK:STDOUT:   %p.param_patt.4d3: %pattern_type.6b2 = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt.613: %pattern_type.6b2 = wrapper_binding_pattern p, %p.param_patt.4d3 [concrete]
// CHECK:STDOUT:   %Classify64.type: type = fn_type @Classify64 [concrete]
// CHECK:STDOUT:   %Classify64: %Classify64.type = struct_value () [concrete]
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
// CHECK:STDOUT:   %Copy.impl_witness.705: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Pair.Both.type.409: type = fn_type @Pair.Both, @Pair(%i64) [concrete]
// CHECK:STDOUT:   %Pair.Both.db2: %Pair.Both.type.409 = struct_value () [concrete]
// CHECK:STDOUT:   %uninit.1e4: %.d43 = uninitialized_value [concrete]
// CHECK:STDOUT:   %Pair.val.34a: %Pair.e38 = struct_value (%int_1.5c2, %uninit.1e4) [concrete]
// CHECK:STDOUT:   %.bdf: ref %Pair.e38 = temporary invalid, %Pair.val.34a [concrete]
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
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.352: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_64) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.864: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.352) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.6b9: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet.864) [concrete]
// CHECK:STDOUT:   %.b6d: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.6b9, %ImplicitAs.facet.864 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.125: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.125 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.a72: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_64) [concrete]
// CHECK:STDOUT:   %bound_method.2a1: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87 [concrete]
// CHECK:STDOUT:   %int_3.dc6: %i64 = int_value 3 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5f4: <bound method> = bound_method %int_4.0c1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e [concrete]
// CHECK:STDOUT:   %bound_method.bb4: <bound method> = bound_method %int_4.0c1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87 [concrete]
// CHECK:STDOUT:   %int_4.ff1: %i64 = int_value 4 [concrete]
// CHECK:STDOUT:   %AddWith.type.5d6: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.bd5: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.05a(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.339: %Int.as.AddWith.impl.Op.type.bd5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.2: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %U.51d: %ImplicitAs.type.7163d0.2 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.abf: <witness> = impl_witness imports.%AddWith.impl_witness_table.f9e, @Int.as.AddWith.impl.05a(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.facet.c42: %AddWith.type.5d6 = facet_value %i32, (%AddWith.impl_witness.abf) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.471: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.c42) [concrete]
// CHECK:STDOUT:   %.1f1: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.471, %AddWith.facet.c42 [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.85f: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.05a(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.e4c: %Int.as.AddWith.impl.Op.type.85f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.453: <specific function> = specific_function %Int.as.AddWith.impl.Op.e4c, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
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
// CHECK:STDOUT:   %complete_type.062: <witness> = complete_type_witness %tuple.type.fc1 [concrete]
// CHECK:STDOUT:   %complete_type.fa7: <witness> = complete_type_witness %tuple.type.35f [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn.e71: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.46e: %Copy.type = facet_value %i64, (%Copy.impl_witness.705) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.751: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.46e) [concrete]
// CHECK:STDOUT:   %.85d: type = fn_type_with_self_type %Copy.WithSelf.Op.type.751, %Copy.facet.46e [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.49e: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.7f0: %Int.as.Copy.impl.Op.type.49e = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn.a7e: <specific function> = specific_function %Int.as.Copy.impl.Op.7f0, @Int.as.Copy.impl.Op(%int_64) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.6b52: @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op.type (%UInt.as.Copy.impl.Op.type.d31) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op (constants.%UInt.as.Copy.impl.Op.97e)]
// CHECK:STDOUT:   %Copy.impl_witness_table.bb0 = impl_witness_table (%Core.import_ref.6b52), @UInt.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT:   %Core.import_ref.6f5a: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5a), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.770450.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.622: @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.bd5) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.339)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.f9e = impl_witness_table (%Core.import_ref.770450.1, %Core.import_ref.622), @Int.as.AddWith.impl.05a [concrete]
// CHECK:STDOUT:   %Core.import_ref.770450.5 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.62c: @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.type.2 (%Int.as.SubWith.impl.Op.type.71af51.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.2 (constants.%Int.as.SubWith.impl.Op.e9451c.1)]
// CHECK:STDOUT:   %SubWith.impl_witness_table.cfe = impl_witness_table (%Core.import_ref.770450.5, %Core.import_ref.62c), @Int.as.SubWith.impl.393 [concrete]
// CHECK:STDOUT:   %Core.Op.21a: @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.type.1 (%Int.as.SubWith.impl.Op.type.71af51.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.1 (constants.%Int.as.SubWith.impl.Op.e9451c.2)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %Pair.Both.decl: @Pair.%Pair.Both.type (%Pair.Both.type.723) = fn_decl @Pair.Both [symbolic = @Pair.%Pair.Both (constants.%Pair.Both.592)] {
// CHECK:STDOUT:     %_.param_patt.loc9_22.1: @Pair.Both.%pattern_type.loc9_22.1 (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %_.param_patt.loc9_22.3 (constants.%_.param_patt.79b)]
// CHECK:STDOUT:     %_.patt.loc9_22.1: @Pair.Both.%pattern_type.loc9_22.1 (%pattern_type.e6836e.1) = wrapper_binding_pattern _, %_.param_patt.loc9_22.1 [symbolic = %_.patt.loc9_22.3 (constants.%_.patt.2a8)]
// CHECK:STDOUT:     %_.param_patt.loc9_22.2: @Pair.Both.%pattern_type.loc9_22.1 (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %_.param_patt.loc9_22.3 (constants.%_.param_patt.79b)]
// CHECK:STDOUT:     %_.patt.loc9_22.2: @Pair.Both.%pattern_type.loc9_22.1 (%pattern_type.e6836e.1) = wrapper_binding_pattern _, %_.param_patt.loc9_22.2 [symbolic = %_.patt.loc9_22.3 (constants.%_.patt.2a8)]
// CHECK:STDOUT:     %return.param_patt.loc9_22.1: @Pair.Both.%pattern_type.loc9_22.2 (%pattern_type.115) = out_param_pattern [symbolic = %return.param_patt.loc9_22.2 (constants.%return.param_patt.8bc)]
// CHECK:STDOUT:     %return.patt.loc9_22.1: @Pair.Both.%pattern_type.loc9_22.2 (%pattern_type.115) = return_slot_pattern %return.param_patt.loc9_22.1, %Pair.loc9_22.2 [symbolic = %return.patt.loc9_22.2 (constants.%return.patt.c07)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Pair.loc9_22.2: type = class_type @Pair, @Pair(constants.%T.d9f) [symbolic = %Pair.loc9_22.1 (constants.%Pair.248)]
// CHECK:STDOUT:     %.loc9_22.11: Core.Form = init_form %Pair.loc9_22.2 [symbolic = %.loc9_22.8 (constants.%.267)]
// CHECK:STDOUT:     %_.param.loc9_22.1: @Pair.Both.%T (%T.d9f) = value_param call_param0
// CHECK:STDOUT:     %_.loc9_22.1: @Pair.Both.%T (%T.d9f) = wrapper_binding _, %_.param.loc9_22.1
// CHECK:STDOUT:     %_.param.loc9_22.2: @Pair.Both.%T (%T.d9f) = value_param call_param1
// CHECK:STDOUT:     %_.loc9_22.2: @Pair.Both.%T (%T.d9f) = wrapper_binding _, %_.param.loc9_22.2
// CHECK:STDOUT:     %return.param: ref @Pair.Both.%Pair.loc9_22.1 (%Pair.248) = out_param call_param2
// CHECK:STDOUT:     %return: ref @Pair.Both.%Pair.loc9_22.1 (%Pair.248) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Pair.decl: %Pair.type = class_decl @Pair [concrete = constants.%Pair.generic] {
// CHECK:STDOUT:     %T.patt.loc9_14.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc9_14.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc9_16.1: type = splice_block %.loc9_16.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %.loc9_16.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc9_14.2: type = symbolic_binding T, 0 [symbolic = %T.loc9_14.1 (constants.%T.d9f)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Classify32.decl: %Classify32.type = fn_decl @Classify32 [concrete = constants.%Classify32] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.5b1 = value_param_pattern [concrete = constants.%p.param_patt.a28]
// CHECK:STDOUT:     %p.patt: %pattern_type.5b1 = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt.88b]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc14_32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc14_32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc14_32: Core.Form = init_form %i32.loc14_32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %p.param: %Pair.e6e = value_param call_param0
// CHECK:STDOUT:     %.loc14_26: type = splice_block %Pair [concrete = constants.%Pair.e6e] {
// CHECK:STDOUT:       %Pair.ref: %Pair.type = name_ref Pair, file.%Pair.decl [concrete = constants.%Pair.generic]
// CHECK:STDOUT:       %i32.loc14_23: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %Pair: type = class_type @Pair, @Pair(constants.%i32) [concrete = constants.%Pair.e6e]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %Pair.e6e = wrapper_binding p, %p.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Classify64.decl: %Classify64.type = fn_decl @Classify64 [concrete = constants.%Classify64] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.6b2 = value_param_pattern [concrete = constants.%p.param_patt.4d3]
// CHECK:STDOUT:     %p.patt: %pattern_type.6b2 = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt.613]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc21_32: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %p.param: %Pair.e38 = value_param call_param0
// CHECK:STDOUT:     %.loc21_26: type = splice_block %Pair [concrete = constants.%Pair.e38] {
// CHECK:STDOUT:       %Pair.ref: %Pair.type = name_ref Pair, file.%Pair.decl [concrete = constants.%Pair.generic]
// CHECK:STDOUT:       %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:       %Pair: type = class_type @Pair, @Pair(constants.%i64) [concrete = constants.%Pair.e38]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %Pair.e38 = wrapper_binding p, %p.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Run.decl: %Run.type = fn_decl @Run [concrete = constants.%Run] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc31 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc31: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc31: Core.Form = init_form %i32.loc31 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @Pair(%T.loc9_14.2: type) {
// CHECK:STDOUT:   %T.patt.loc9_14.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc9_14.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc9_14.1: type = symbolic_binding T, 0 [symbolic = %T.loc9_14.1 (constants.%T.d9f)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc9_14.1 [symbolic = %pattern_type (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %x.param_patt: @Pair.%pattern_type (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %x.param_patt (constants.%x.param_patt.488)]
// CHECK:STDOUT:   %x.patt: @Pair.%pattern_type (%pattern_type.e6836e.1) = wrapper_binding_pattern x, %x.param_patt [symbolic = %x.patt (constants.%x.patt.c5e)]
// CHECK:STDOUT:   %y.param_patt: @Pair.%pattern_type (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %y.param_patt (constants.%y.param_patt.dea)]
// CHECK:STDOUT:   %y.patt: @Pair.%pattern_type (%pattern_type.e6836e.1) = wrapper_binding_pattern y, %y.param_patt [symbolic = %y.patt (constants.%y.patt.86c)]
// CHECK:STDOUT:   %require_complete.loc10: <witness> = require_complete_type %T.loc9_14.1 [symbolic = %require_complete.loc10 (constants.%require_complete.4b70cb.1)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T.loc9_14.1, %T.loc9_14.1) [symbolic = %tuple.type (constants.%tuple.type.39d)]
// CHECK:STDOUT:   %.loc12_1.14: type = custom_layout_type {size=0, align=0, .Both@0: @Pair.%tuple.type (%tuple.type.39d)} [symbolic = %.loc12_1.14 (constants.%.9275)]
// CHECK:STDOUT:   %struct_type.discriminant.payload: type = struct_type {.discriminant: %u1, .payload: @Pair.%.loc12_1.14 (%.9275)} [symbolic = %struct_type.discriminant.payload (constants.%struct_type.discriminant.payload.696)]
// CHECK:STDOUT:   %complete_type.loc12_1.2: <witness> = complete_type_witness %struct_type.discriminant.payload [symbolic = %complete_type.loc12_1.2 (constants.%complete_type.ba8)]
// CHECK:STDOUT:   %Pair.Both.type: type = fn_type @Pair.Both, @Pair(%T.loc9_14.1) [symbolic = %Pair.Both.type (constants.%Pair.Both.type.723)]
// CHECK:STDOUT:   %Pair.Both: @Pair.%Pair.Both.type (%Pair.Both.type.723) = struct_value () [symbolic = %Pair.Both (constants.%Pair.Both.592)]
// CHECK:STDOUT:   %Pair: type = class_type @Pair, @Pair(%T.loc9_14.1) [symbolic = %Pair (constants.%Pair.248)]
// CHECK:STDOUT:   %require_complete.loc12: <witness> = require_complete_type %Pair [symbolic = %require_complete.loc12 (constants.%require_complete.0ab)]
// CHECK:STDOUT:   %uninit.loc12_1.2: @Pair.%.loc12_1.14 (%.9275) = uninitialized_value [symbolic = %uninit.loc12_1.2 (constants.%uninit.01b)]
// CHECK:STDOUT:   %Pair.val: @Pair.%Pair (%Pair.248) = struct_value (constants.%int_1.5c2, %uninit.loc12_1.2) [symbolic = %Pair.val (constants.%Pair.val.143)]
// CHECK:STDOUT:   %.loc12_1.15: ref @Pair.%Pair (%Pair.248) = temporary invalid, %Pair.val [symbolic = %.loc12_1.15 (constants.%.4d9)]
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     %x.param: @Pair.%T.loc9_14.1 (%T.d9f) = value_param call_param0
// CHECK:STDOUT:     %T.ref.loc10_11: type = name_ref T, %T.loc9_14.2 [symbolic = %T.loc9_14.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %x: @Pair.%T.loc9_14.1 (%T.d9f) = wrapper_binding x, %x.param
// CHECK:STDOUT:     %y.param: @Pair.%T.loc9_14.1 (%T.d9f) = value_param call_param1
// CHECK:STDOUT:     %T.ref.loc10_17: type = name_ref T, %T.loc9_14.2 [symbolic = %T.loc9_14.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %y: @Pair.%T.loc9_14.1 (%T.d9f) = wrapper_binding y, %y.param
// CHECK:STDOUT:     %.loc12_1.1: type = custom_layout_type {size=0, align=0, .Both@0: %tuple.type.39d} [symbolic = %.loc12_1.14 (constants.%.9275)]
// CHECK:STDOUT:     %complete_type.loc12_1.1: <witness> = complete_type_witness constants.%struct_type.discriminant.payload.696 [symbolic = %complete_type.loc12_1.2 (constants.%complete_type.ba8)]
// CHECK:STDOUT:     %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem0.loc12_1.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:     %bound_method.loc12_1.1: <bound method> = bound_method %int_1, %impl.elem0.loc12_1.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:     %specific_fn.loc12_1.1: <specific function> = specific_function %impl.elem0.loc12_1.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:     %bound_method.loc12_1.2: <bound method> = bound_method %int_1, %specific_fn.loc12_1.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc12_1.2(%int_1) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc12_1.2: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc12_1.3: %u1 = converted %int_1, %.loc12_1.2 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc12_1.4: %struct_type.discriminant = struct_literal (%.loc12_1.3) [concrete = constants.%struct]
// CHECK:STDOUT:     %impl.elem0.loc12_1.2: %.b74 = impl_witness_access constants.%Copy.impl_witness.dff, element0 [concrete = constants.%UInt.as.Copy.impl.Op.028]
// CHECK:STDOUT:     %bound_method.loc12_1.3: <bound method> = bound_method %.loc12_1.3, %impl.elem0.loc12_1.2 [concrete = constants.%UInt.as.Copy.impl.Op.bound]
// CHECK:STDOUT:     %specific_fn.loc12_1.2: <specific function> = specific_function %impl.elem0.loc12_1.2, @UInt.as.Copy.impl.Op(constants.%int_1.5b8) [concrete = constants.%UInt.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc12_1.4: <bound method> = bound_method %.loc12_1.3, %specific_fn.loc12_1.2 [concrete = constants.%bound_method.357]
// CHECK:STDOUT:     %UInt.as.Copy.impl.Op.call: init %u1 = call %bound_method.loc12_1.4(%.loc12_1.3) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc12_1.5: ref @Pair.%Pair (%Pair.248) = temporary_storage
// CHECK:STDOUT:     %.loc12_1.6: ref %u1 = class_element_access %.loc12_1.5, element0
// CHECK:STDOUT:     %.loc12_1.7: init %u1 to %.loc12_1.6 = in_place_init %UInt.as.Copy.impl.Op.call [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:     %.loc12_1.8: ref @Pair.%.loc12_1.14 (%.9275) = class_element_access %.loc12_1.5, element1
// CHECK:STDOUT:     %uninit.loc12_1.1: @Pair.%.loc12_1.14 (%.9275) = uninitialized_value [symbolic = %uninit.loc12_1.2 (constants.%uninit.01b)]
// CHECK:STDOUT:     %.loc12_1.9: init @Pair.%.loc12_1.14 (%.9275) to %.loc12_1.8 = in_place_init %uninit.loc12_1.1 [symbolic = %uninit.loc12_1.2 (constants.%uninit.01b)]
// CHECK:STDOUT:     %.loc12_1.10: init @Pair.%Pair (%Pair.248) to %.loc12_1.5 = class_init (%.loc12_1.7, %.loc12_1.9) [symbolic = %Pair.val (constants.%Pair.val.143)]
// CHECK:STDOUT:     %.loc12_1.11: init @Pair.%Pair (%Pair.248) = converted %.loc12_1.4, %.loc12_1.10 [symbolic = %Pair.val (constants.%Pair.val.143)]
// CHECK:STDOUT:     %.loc12_1.12: ref @Pair.%Pair (%Pair.248) = temporary %.loc12_1.5, %.loc12_1.11 [symbolic = %.loc12_1.15 (constants.%.4d9)]
// CHECK:STDOUT:     %.loc12_1.13: @Pair.%Pair (%Pair.248) = acquire_value %.loc12_1.12 [symbolic = %Pair.val (constants.%Pair.val.143)]
// CHECK:STDOUT:     %Neither: @Pair.%Pair (%Pair.248) = alias_binding Neither, %.loc12_1.13 [symbolic = %Pair.val (constants.%Pair.val.143)]
// CHECK:STDOUT:     complete_type_witness = %complete_type.loc12_1.1
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%Pair.248
// CHECK:STDOUT:     .T = <poisoned>
// CHECK:STDOUT:     .Both = generated.%Pair.Both.decl
// CHECK:STDOUT:     .Neither = %Neither
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Pair.Both(@Pair.%T.loc9_14.2: type) {
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0 [symbolic = %T (constants.%T.d9f)]
// CHECK:STDOUT:   %pattern_type.loc9_22.1: type = pattern_type %T [symbolic = %pattern_type.loc9_22.1 (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %_.param_patt.loc9_22.3: @Pair.Both.%pattern_type.loc9_22.1 (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %_.param_patt.loc9_22.3 (constants.%_.param_patt.79b)]
// CHECK:STDOUT:   %_.patt.loc9_22.3: @Pair.Both.%pattern_type.loc9_22.1 (%pattern_type.e6836e.1) = wrapper_binding_pattern _, %_.param_patt.loc9_22.3 [symbolic = %_.patt.loc9_22.3 (constants.%_.patt.2a8)]
// CHECK:STDOUT:   %Pair.loc9_22.1: type = class_type @Pair, @Pair(%T) [symbolic = %Pair.loc9_22.1 (constants.%Pair.248)]
// CHECK:STDOUT:   %.loc9_22.8: Core.Form = init_form %Pair.loc9_22.1 [symbolic = %.loc9_22.8 (constants.%.267)]
// CHECK:STDOUT:   %pattern_type.loc9_22.2: type = pattern_type %Pair.loc9_22.1 [symbolic = %pattern_type.loc9_22.2 (constants.%pattern_type.115)]
// CHECK:STDOUT:   %return.param_patt.loc9_22.2: @Pair.Both.%pattern_type.loc9_22.2 (%pattern_type.115) = out_param_pattern [symbolic = %return.param_patt.loc9_22.2 (constants.%return.param_patt.8bc)]
// CHECK:STDOUT:   %return.patt.loc9_22.2: @Pair.Both.%pattern_type.loc9_22.2 (%pattern_type.115) = return_slot_pattern %return.param_patt.loc9_22.2, %Pair.loc9_22.1 [symbolic = %return.patt.loc9_22.2 (constants.%return.patt.c07)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc9_22.1: <witness> = require_complete_type %T [symbolic = %require_complete.loc9_22.1 (constants.%require_complete.4b70cb.1)]
// CHECK:STDOUT:   %require_complete.loc9_22.2: <witness> = require_complete_type %Pair.loc9_22.1 [symbolic = %require_complete.loc9_22.2 (constants.%require_complete.0ab)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T, %T) [symbolic = %tuple.type (constants.%tuple.type.39d)]
// CHECK:STDOUT:   %.loc9_22.9: type = custom_layout_type {size=0, align=0, .Both@0: @Pair.Both.%tuple.type (%tuple.type.39d)} [symbolic = %.loc9_22.9 (constants.%.9275)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.loc9_22.3: <witness> = lookup_impl_witness %T, @Copy [symbolic = %Copy.lookup_impl_witness.loc9_22.3 (constants.%Copy.lookup_impl_witness.37b)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %T, (%Copy.lookup_impl_witness.loc9_22.3) [symbolic = %Copy.facet (constants.%Copy.facet.b0f)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.d11)]
// CHECK:STDOUT:   %.loc9_22.10: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet [symbolic = %.loc9_22.10 (constants.%.f1c)]
// CHECK:STDOUT:   %impl.elem0.loc9_22.4: @Pair.Both.%.loc9_22.10 (%.f1c) = impl_witness_access %Copy.lookup_impl_witness.loc9_22.3, element0 [symbolic = %impl.elem0.loc9_22.4 (constants.%impl.elem0.989)]
// CHECK:STDOUT:   %specific_impl_fn.loc9_22.3: <specific function> = specific_impl_function %impl.elem0.loc9_22.4, @Copy.WithSelf.Op(%Copy.facet) [symbolic = %specific_impl_fn.loc9_22.3 (constants.%specific_impl_fn.8fe)]
// CHECK:STDOUT:   %require_complete.loc9_22.3: <witness> = require_complete_type %tuple.type [symbolic = %require_complete.loc9_22.3 (constants.%require_complete.b1a)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%_.param.loc9_22.1: @Pair.Both.%T (%T.d9f), %_.param.loc9_22.2: @Pair.Both.%T (%T.d9f)) -> out %return.param: @Pair.Both.%Pair.loc9_22.1 (%Pair.248) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %.loc9_22.1: ref %u1 = class_element_access %return.param, element0
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0.loc9_22.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:     %bound_method.loc9_22.1: <bound method> = bound_method %int_0, %impl.elem0.loc9_22.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0.loc9_22.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:     %bound_method.loc9_22.2: <bound method> = bound_method %int_0, %specific_fn [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc9_22.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc9_22.2: init %u1 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc9_22.3: init %u1 to %.loc9_22.1 = in_place_init %.loc9_22.2 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:     %.loc9_22.4: ref @Pair.Both.%.loc9_22.9 (%.9275) = class_element_access %return.param, element1
// CHECK:STDOUT:     %.loc9_22.5: ref @Pair.Both.%tuple.type (%tuple.type.39d) = class_element_access %.loc9_22.4, element0
// CHECK:STDOUT:     %Copy.lookup_impl_witness.loc9_22.1: <witness> = lookup_impl_witness constants.%T.d9f, @Copy [symbolic = %Copy.lookup_impl_witness.loc9_22.3 (constants.%Copy.lookup_impl_witness.37b)]
// CHECK:STDOUT:     %impl.elem0.loc9_22.2: @Pair.Both.%.loc9_22.10 (%.f1c) = impl_witness_access %Copy.lookup_impl_witness.loc9_22.1, element0 [symbolic = %impl.elem0.loc9_22.4 (constants.%impl.elem0.989)]
// CHECK:STDOUT:     %bound_method.loc9_22.3: <bound method> = bound_method %_.param.loc9_22.1, %impl.elem0.loc9_22.2
// CHECK:STDOUT:     %specific_impl_fn.loc9_22.1: <specific function> = specific_impl_function %impl.elem0.loc9_22.2, @Copy.WithSelf.Op(constants.%Copy.facet.b0f) [symbolic = %specific_impl_fn.loc9_22.3 (constants.%specific_impl_fn.8fe)]
// CHECK:STDOUT:     %bound_method.loc9_22.4: <bound method> = bound_method %_.param.loc9_22.1, %specific_impl_fn.loc9_22.1
// CHECK:STDOUT:     %tuple.elem0: ref @Pair.Both.%T (%T.d9f) = tuple_access %.loc9_22.5, element0
// CHECK:STDOUT:     %Copy.WithSelf.Op.call.loc9_22.1: init @Pair.Both.%T (%T.d9f) to %tuple.elem0 = call %bound_method.loc9_22.4(%_.param.loc9_22.1)
// CHECK:STDOUT:     %Copy.lookup_impl_witness.loc9_22.2: <witness> = lookup_impl_witness constants.%T.d9f, @Copy [symbolic = %Copy.lookup_impl_witness.loc9_22.3 (constants.%Copy.lookup_impl_witness.37b)]
// CHECK:STDOUT:     %impl.elem0.loc9_22.3: @Pair.Both.%.loc9_22.10 (%.f1c) = impl_witness_access %Copy.lookup_impl_witness.loc9_22.2, element0 [symbolic = %impl.elem0.loc9_22.4 (constants.%impl.elem0.989)]
// CHECK:STDOUT:     %bound_method.loc9_22.5: <bound method> = bound_method %_.param.loc9_22.2, %impl.elem0.loc9_22.3
// CHECK:STDOUT:     %specific_impl_fn.loc9_22.2: <specific function> = specific_impl_function %impl.elem0.loc9_22.3, @Copy.WithSelf.Op(constants.%Copy.facet.b0f) [symbolic = %specific_impl_fn.loc9_22.3 (constants.%specific_impl_fn.8fe)]
// CHECK:STDOUT:     %bound_method.loc9_22.6: <bound method> = bound_method %_.param.loc9_22.2, %specific_impl_fn.loc9_22.2
// CHECK:STDOUT:     %tuple.elem1: ref @Pair.Both.%T (%T.d9f) = tuple_access %.loc9_22.5, element1
// CHECK:STDOUT:     %Copy.WithSelf.Op.call.loc9_22.2: init @Pair.Both.%T (%T.d9f) to %tuple.elem1 = call %bound_method.loc9_22.6(%_.param.loc9_22.2)
// CHECK:STDOUT:     %.loc10_19.1: @Pair.Both.%tuple.type (%tuple.type.39d) = tuple_literal (%Copy.WithSelf.Op.call.loc9_22.1, %Copy.WithSelf.Op.call.loc9_22.2)
// CHECK:STDOUT:     %.loc10_19.2: init @Pair.Both.%T (%T.d9f) to %tuple.elem0 = in_place_init %Copy.WithSelf.Op.call.loc9_22.1
// CHECK:STDOUT:     %.loc10_19.3: init @Pair.Both.%T (%T.d9f) to %tuple.elem1 = in_place_init %Copy.WithSelf.Op.call.loc9_22.2
// CHECK:STDOUT:     %.loc10_19.4: init @Pair.Both.%tuple.type (%tuple.type.39d) to %.loc9_22.5 = tuple_init (%.loc10_19.2, %.loc10_19.3)
// CHECK:STDOUT:     %.loc9_22.6: init @Pair.Both.%tuple.type (%tuple.type.39d) = converted %.loc10_19.1, %.loc10_19.4
// CHECK:STDOUT:     %.loc9_22.7: init @Pair.Both.%Pair.loc9_22.1 (%Pair.248) to %return.param = class_init (%.loc9_22.3, %.loc9_22.6)
// CHECK:STDOUT:     return %.loc9_22.7 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Classify32(%p.param: %Pair.e6e) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %Pair.e6e = name_ref p, %p
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.5b1 = expr_pattern %Neither.ref [concrete] in {
// CHECK:STDOUT:       %.loc16_10.2: %Pair.e6e = specific_constant @Pair.%Neither, @Pair(constants.%i32) [concrete = constants.%Pair.val.352]
// CHECK:STDOUT:       %Neither.ref: %Pair.e6e = name_ref Neither, %.loc16_10.2 [concrete = constants.%Pair.val.352]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc16_10.1: %Pair.e6e = splice_block %Neither.ref [concrete = constants.%Pair.val.352] {
// CHECK:STDOUT:     %.loc16_10.2: %Pair.e6e = specific_constant @Pair.%Neither, @Pair(constants.%i32) [concrete = constants.%Pair.val.352]
// CHECK:STDOUT:     %Neither.ref: %Pair.e6e = name_ref Neither, %.loc16_10.2 [concrete = constants.%Pair.val.352]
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
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_1.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_1.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Classify64(%p.param: %Pair.e38) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %Pair.e38 = name_ref p, %p
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.6b2 = expr_pattern %Neither.ref [concrete] in {
// CHECK:STDOUT:       %.loc23_10.2: %Pair.e38 = specific_constant @Pair.%Neither, @Pair(constants.%i64) [concrete = constants.%Pair.val.34a]
// CHECK:STDOUT:       %Neither.ref: %Pair.e38 = name_ref Neither, %.loc23_10.2 [concrete = constants.%Pair.val.34a]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc23_10.1: %Pair.e38 = splice_block %Neither.ref [concrete = constants.%Pair.val.34a] {
// CHECK:STDOUT:     %.loc23_10.2: %Pair.e38 = specific_constant @Pair.%Neither, @Pair(constants.%i64) [concrete = constants.%Pair.val.34a]
// CHECK:STDOUT:     %Neither.ref: %Pair.e38 = name_ref Neither, %.loc23_10.2 [concrete = constants.%Pair.val.34a]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_1.loc23: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc23_19.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc23_19.1: <bound method> = bound_method %int_1.loc23, %impl.elem0.loc23_19.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc23_19.1: <specific function> = specific_function %impl.elem0.loc23_19.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc23_19.2: <bound method> = bound_method %int_1.loc23, %specific_fn.loc23_19.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23_19: init %u1 = call %bound_method.loc23_19.2(%int_1.loc23) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc23_19.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23_19 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc23_19.2: %u1 = converted %int_1.loc23, %.loc23_19.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc23_19.3: ref %u1 = class_element_access %p.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc23_19.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc23_19.3: <bound method> = bound_method %.loc23_19.2, %impl.elem0.loc23_19.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc23_19.2: <specific function> = specific_function %impl.elem0.loc23_19.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc23_19.4: <bound method> = bound_method %.loc23_19.2, %specific_fn.loc23_19.2 [concrete = constants.%bound_method.6e8]
// CHECK:STDOUT:   %.loc23_19.4: %u1 = acquire_value %.loc23_19.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc23_19.4(%.loc23_19.2, %.loc23_19.4)
// CHECK:STDOUT:   %.loc23_19.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc23_19.6: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc23_19.5
// CHECK:STDOUT:   if %.loc23_19.6 br !match.case.then else br !match.case.else
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc23_32: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc23_32.1: <bound method> = bound_method %int_0, %impl.elem0.loc23_32 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc23_32: <specific function> = specific_function %impl.elem0.loc23_32, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc23_32.2: <bound method> = bound_method %int_0, %specific_fn.loc23_32 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23_32: init %i32 = call %bound_method.loc23_32.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc23_32: init %i32 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc23_32 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc23_32
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else:
// CHECK:STDOUT:   %int_1.loc24: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc24: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc24_26.1: <bound method> = bound_method %int_1.loc24, %impl.elem0.loc24 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc24: <specific function> = specific_function %impl.elem0.loc24, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc24_26.2: <bound method> = bound_method %int_1.loc24, %specific_fn.loc24 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc24: init %i32 = call %bound_method.loc24_26.2(%int_1.loc24) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc24: init %i32 = converted %int_1.loc24, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc24 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   return %.loc24
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_1.3(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc12_1.4(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Pair.ref.loc32_22: %Pair.type = name_ref Pair, file.%Pair.decl [concrete = constants.%Pair.generic]
// CHECK:STDOUT:   %i32.loc32_27: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Pair.loc32_30: type = class_type @Pair, @Pair(constants.%i32) [concrete = constants.%Pair.e6e]
// CHECK:STDOUT:   %.loc32_31: %Pair.Both.type.10a = specific_constant generated.%Pair.Both.decl, @Pair(constants.%i32) [concrete = constants.%Pair.Both.8d2]
// CHECK:STDOUT:   %Both.ref.loc32: %Pair.Both.type.10a = name_ref Both, %.loc32_31 [concrete = constants.%Pair.Both.8d2]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %int_2.loc32: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %Pair.Both.specific_fn.loc32: <specific function> = specific_function %Both.ref.loc32, @Pair.Both(constants.%i32) [concrete = constants.%Pair.Both.specific_fn.e4f]
// CHECK:STDOUT:   %.loc32_41.1: ref %Pair.e6e = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc32_37: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc32_37.1: <bound method> = bound_method %int_1, %impl.elem0.loc32_37 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc32_37: <specific function> = specific_function %impl.elem0.loc32_37, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc32_37.2: <bound method> = bound_method %int_1, %specific_fn.loc32_37 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc32_37: init %i32 = call %bound_method.loc32_37.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc32_37.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc32_37 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc32_37.2: %i32 = converted %int_1, %.loc32_37.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %impl.elem0.loc32_40: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc32_40.1: <bound method> = bound_method %int_2.loc32, %impl.elem0.loc32_40 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.93f]
// CHECK:STDOUT:   %specific_fn.loc32_40: <specific function> = specific_function %impl.elem0.loc32_40, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc32_40.2: <bound method> = bound_method %int_2.loc32, %specific_fn.loc32_40 [concrete = constants.%bound_method.7df]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc32_40: init %i32 = call %bound_method.loc32_40.2(%int_2.loc32) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc32_40.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc32_40 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc32_40.2: %i32 = converted %int_2.loc32, %.loc32_40.1 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %Pair.Both.call.loc32: init %Pair.e6e to %.loc32_41.1 = call %Pair.Both.specific_fn.loc32(%.loc32_37.2, %.loc32_40.2)
// CHECK:STDOUT:   %.loc32_41.2: ref %Pair.e6e = temporary %.loc32_41.1, %Pair.Both.call.loc32
// CHECK:STDOUT:   %.loc32_41.3: %Pair.e6e = acquire_value %.loc32_41.2
// CHECK:STDOUT:   %.loc32_18: type = splice_block %Pair.loc32_18 [concrete = constants.%Pair.e6e] {
// CHECK:STDOUT:     %Pair.ref.loc32_10: %Pair.type = name_ref Pair, file.%Pair.decl [concrete = constants.%Pair.generic]
// CHECK:STDOUT:     %i32.loc32_15: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %Pair.loc32_18: type = class_type @Pair, @Pair(constants.%i32) [concrete = constants.%Pair.e6e]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %a: %Pair.e6e = wrapper_binding a, %.loc32_41.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %a.patt: %pattern_type.5b1 = value_binding_pattern a [concrete = constants.%a.patt.756]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Pair.ref.loc33_22: %Pair.type = name_ref Pair, file.%Pair.decl [concrete = constants.%Pair.generic]
// CHECK:STDOUT:   %i64.loc33_27: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %Pair.loc33_30: type = class_type @Pair, @Pair(constants.%i64) [concrete = constants.%Pair.e38]
// CHECK:STDOUT:   %.loc33_31: %Pair.Both.type.409 = specific_constant generated.%Pair.Both.decl, @Pair(constants.%i64) [concrete = constants.%Pair.Both.db2]
// CHECK:STDOUT:   %Both.ref.loc33: %Pair.Both.type.409 = name_ref Both, %.loc33_31 [concrete = constants.%Pair.Both.db2]
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %int_4: Core.IntLiteral = int_value 4 [concrete = constants.%int_4.0c1]
// CHECK:STDOUT:   %Pair.Both.specific_fn.loc33: <specific function> = specific_function %Both.ref.loc33, @Pair.Both(constants.%i64) [concrete = constants.%Pair.Both.specific_fn.ac5]
// CHECK:STDOUT:   %.loc33_41.1: ref %Pair.e38 = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc33_37: %.b6d = impl_witness_access constants.%ImplicitAs.impl_witness.352, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.44e]
// CHECK:STDOUT:   %bound_method.loc33_37.1: <bound method> = bound_method %int_3, %impl.elem0.loc33_37 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.a72]
// CHECK:STDOUT:   %specific_fn.loc33_37: <specific function> = specific_function %impl.elem0.loc33_37, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87]
// CHECK:STDOUT:   %bound_method.loc33_37.2: <bound method> = bound_method %int_3, %specific_fn.loc33_37 [concrete = constants.%bound_method.2a1]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc33_37: init %i64 = call %bound_method.loc33_37.2(%int_3) [concrete = constants.%int_3.dc6]
// CHECK:STDOUT:   %.loc33_37.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc33_37 [concrete = constants.%int_3.dc6]
// CHECK:STDOUT:   %.loc33_37.2: %i64 = converted %int_3, %.loc33_37.1 [concrete = constants.%int_3.dc6]
// CHECK:STDOUT:   %impl.elem0.loc33_40: %.b6d = impl_witness_access constants.%ImplicitAs.impl_witness.352, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.44e]
// CHECK:STDOUT:   %bound_method.loc33_40.1: <bound method> = bound_method %int_4, %impl.elem0.loc33_40 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5f4]
// CHECK:STDOUT:   %specific_fn.loc33_40: <specific function> = specific_function %impl.elem0.loc33_40, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87]
// CHECK:STDOUT:   %bound_method.loc33_40.2: <bound method> = bound_method %int_4, %specific_fn.loc33_40 [concrete = constants.%bound_method.bb4]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc33_40: init %i64 = call %bound_method.loc33_40.2(%int_4) [concrete = constants.%int_4.ff1]
// CHECK:STDOUT:   %.loc33_40.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc33_40 [concrete = constants.%int_4.ff1]
// CHECK:STDOUT:   %.loc33_40.2: %i64 = converted %int_4, %.loc33_40.1 [concrete = constants.%int_4.ff1]
// CHECK:STDOUT:   %Pair.Both.call.loc33: init %Pair.e38 to %.loc33_41.1 = call %Pair.Both.specific_fn.loc33(%.loc33_37.2, %.loc33_40.2)
// CHECK:STDOUT:   %.loc33_41.2: ref %Pair.e38 = temporary %.loc33_41.1, %Pair.Both.call.loc33
// CHECK:STDOUT:   %.loc33_41.3: %Pair.e38 = acquire_value %.loc33_41.2
// CHECK:STDOUT:   %.loc33_18: type = splice_block %Pair.loc33_18 [concrete = constants.%Pair.e38] {
// CHECK:STDOUT:     %Pair.ref.loc33_10: %Pair.type = name_ref Pair, file.%Pair.decl [concrete = constants.%Pair.generic]
// CHECK:STDOUT:     %i64.loc33_15: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %Pair.loc33_18: type = class_type @Pair, @Pair(constants.%i64) [concrete = constants.%Pair.e38]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %b: %Pair.e38 = wrapper_binding b, %.loc33_41.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %b.patt: %pattern_type.6b2 = value_binding_pattern b [concrete = constants.%b.patt.d16]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Classify32.ref: %Classify32.type = name_ref Classify32, file.%Classify32.decl [concrete = constants.%Classify32]
// CHECK:STDOUT:   %a.ref: %Pair.e6e = name_ref a, %a
// CHECK:STDOUT:   %Classify32.call: init %i32 = call %Classify32.ref(%a.ref)
// CHECK:STDOUT:   %Classify64.ref: %Classify64.type = name_ref Classify64, file.%Classify64.decl [concrete = constants.%Classify64]
// CHECK:STDOUT:   %b.ref: %Pair.e38 = name_ref b, %b
// CHECK:STDOUT:   %Classify64.call: init %i32 = call %Classify64.ref(%b.ref)
// CHECK:STDOUT:   %impl.elem1.loc34_24: %.1f1 = impl_witness_access constants.%AddWith.impl_witness.abf, element1 [concrete = constants.%Int.as.AddWith.impl.Op.e4c]
// CHECK:STDOUT:   %bound_method.loc34_24.1: <bound method> = bound_method %Classify32.call, %impl.elem1.loc34_24
// CHECK:STDOUT:   %specific_fn.loc34_24: <specific function> = specific_function %impl.elem1.loc34_24, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.453]
// CHECK:STDOUT:   %bound_method.loc34_24.2: <bound method> = bound_method %Classify32.call, %specific_fn.loc34_24
// CHECK:STDOUT:   %.loc34_22.1: %i32 = value_of_initializer %Classify32.call
// CHECK:STDOUT:   %.loc34_22.2: %i32 = converted %Classify32.call, %.loc34_22.1
// CHECK:STDOUT:   %.loc34_38.1: %i32 = value_of_initializer %Classify64.call
// CHECK:STDOUT:   %.loc34_38.2: %i32 = converted %Classify64.call, %.loc34_38.1
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc34_24.2(%.loc34_22.2, %.loc34_38.2)
// CHECK:STDOUT:   %int_2.loc34: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %impl.elem1.loc34_40: %.2e1 = impl_witness_access constants.%SubWith.impl_witness.ddd, element1 [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.2]
// CHECK:STDOUT:   %bound_method.loc34_40.1: <bound method> = bound_method %Int.as.AddWith.impl.Op.call, %impl.elem1.loc34_40
// CHECK:STDOUT:   %specific_fn.loc34_40: <specific function> = specific_function %impl.elem1.loc34_40, @Int.as.SubWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.specific_fn.ea7552.1]
// CHECK:STDOUT:   %bound_method.loc34_40.2: <bound method> = bound_method %Int.as.AddWith.impl.Op.call, %specific_fn.loc34_40
// CHECK:STDOUT:   %.loc34_24.1: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc34_24.2: %i32 = converted %Int.as.AddWith.impl.Op.call, %.loc34_24.1
// CHECK:STDOUT:   %.loc34_40: %Int.as.SubWith.impl.Op.type.1d0fca.1 = specific_constant imports.%Core.Op.21a, @Int.as.SubWith.impl.393(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.SubWith.impl.Op.type.1d0fca.1 = name_ref Op, %.loc34_40 [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.1]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.bound: <bound method> = bound_method %.loc34_24.2, %Op.ref
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.SubWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.specific_fn.ea7552.2]
// CHECK:STDOUT:   %bound_method.loc34_40.3: <bound method> = bound_method %.loc34_24.2, %Int.as.SubWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc34: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc34_42.1: <bound method> = bound_method %int_2.loc34, %impl.elem0.loc34 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.93f]
// CHECK:STDOUT:   %specific_fn.loc34_42: <specific function> = specific_function %impl.elem0.loc34, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc34_42.2: <bound method> = bound_method %int_2.loc34, %specific_fn.loc34_42 [concrete = constants.%bound_method.7df]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc34: init %i32 = call %bound_method.loc34_42.2(%int_2.loc34) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc34_42.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc34 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc34_42.2: %i32 = converted %int_2.loc34, %.loc34_42.1 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.call: init %i32 = call %bound_method.loc34_40.3(%.loc34_24.2, %.loc34_42.2)
// CHECK:STDOUT:   return %Int.as.SubWith.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc33_41.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc33_41.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc33_41.3(%self.param: ref %tuple.type.fc1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc33_41.4(%self.param: ref %.d43) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc33_41.5(%self.param: ref %struct_type.discriminant.payload.b29) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc33_41.6(%self.param: ref %Pair.e38) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc32_41.1(%self.param: ref %tuple.type.35f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc32_41.2(%self.param: ref %.434) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc32_41.3(%self.param: ref %struct_type.discriminant.payload.6f3) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc32_41.4(%self.param: ref %Pair.e6e) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Pair(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc9_14.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc9_14.1 => constants.%T.d9f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Pair.Both(constants.%T.d9f) {
// CHECK:STDOUT:   %T => constants.%T.d9f
// CHECK:STDOUT:   %pattern_type.loc9_22.1 => constants.%pattern_type.e6836e.1
// CHECK:STDOUT:   %_.param_patt.loc9_22.3 => constants.%_.param_patt.79b
// CHECK:STDOUT:   %_.patt.loc9_22.3 => constants.%_.patt.2a8
// CHECK:STDOUT:   %Pair.loc9_22.1 => constants.%Pair.248
// CHECK:STDOUT:   %.loc9_22.8 => constants.%.267
// CHECK:STDOUT:   %pattern_type.loc9_22.2 => constants.%pattern_type.115
// CHECK:STDOUT:   %return.param_patt.loc9_22.2 => constants.%return.param_patt.8bc
// CHECK:STDOUT:   %return.patt.loc9_22.2 => constants.%return.patt.c07
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Pair(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc9_14.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc9_14.1 => constants.%i32
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %x.param_patt => constants.%x.param_patt.051
// CHECK:STDOUT:   %x.patt => constants.%x.patt.0f7
// CHECK:STDOUT:   %y.param_patt => constants.%y.param_patt.665
// CHECK:STDOUT:   %y.patt => constants.%y.patt.e18
// CHECK:STDOUT:   %require_complete.loc10 => constants.%complete_type.f8a
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.35f
// CHECK:STDOUT:   %.loc12_1.14 => constants.%.434
// CHECK:STDOUT:   %struct_type.discriminant.payload => constants.%struct_type.discriminant.payload.6f3
// CHECK:STDOUT:   %complete_type.loc12_1.2 => constants.%complete_type.15f
// CHECK:STDOUT:   %Pair.Both.type => constants.%Pair.Both.type.10a
// CHECK:STDOUT:   %Pair.Both => constants.%Pair.Both.8d2
// CHECK:STDOUT:   %Pair => constants.%Pair.e6e
// CHECK:STDOUT:   %require_complete.loc12 => constants.%complete_type.15f
// CHECK:STDOUT:   %uninit.loc12_1.2 => constants.%uninit.e1a
// CHECK:STDOUT:   %Pair.val => constants.%Pair.val.352
// CHECK:STDOUT:   %.loc12_1.15 => constants.%.252
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Pair(constants.%i64) {
// CHECK:STDOUT:   %T.patt.loc9_14.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc9_14.1 => constants.%i64
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.c0e
// CHECK:STDOUT:   %x.param_patt => constants.%x.param_patt.af9
// CHECK:STDOUT:   %x.patt => constants.%x.patt.3ca
// CHECK:STDOUT:   %y.param_patt => constants.%y.param_patt.000
// CHECK:STDOUT:   %y.patt => constants.%y.patt.c1e
// CHECK:STDOUT:   %require_complete.loc10 => constants.%complete_type.4a1
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.fc1
// CHECK:STDOUT:   %.loc12_1.14 => constants.%.d43
// CHECK:STDOUT:   %struct_type.discriminant.payload => constants.%struct_type.discriminant.payload.b29
// CHECK:STDOUT:   %complete_type.loc12_1.2 => constants.%complete_type.f21
// CHECK:STDOUT:   %Pair.Both.type => constants.%Pair.Both.type.409
// CHECK:STDOUT:   %Pair.Both => constants.%Pair.Both.db2
// CHECK:STDOUT:   %Pair => constants.%Pair.e38
// CHECK:STDOUT:   %require_complete.loc12 => constants.%complete_type.f21
// CHECK:STDOUT:   %uninit.loc12_1.2 => constants.%uninit.1e4
// CHECK:STDOUT:   %Pair.val => constants.%Pair.val.34a
// CHECK:STDOUT:   %.loc12_1.15 => constants.%.bdf
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Pair.Both(constants.%i32) {
// CHECK:STDOUT:   %T => constants.%i32
// CHECK:STDOUT:   %pattern_type.loc9_22.1 => constants.%pattern_type.d94
// CHECK:STDOUT:   %_.param_patt.loc9_22.3 => constants.%_.param_patt.477
// CHECK:STDOUT:   %_.patt.loc9_22.3 => constants.%_.patt.493
// CHECK:STDOUT:   %Pair.loc9_22.1 => constants.%Pair.e6e
// CHECK:STDOUT:   %.loc9_22.8 => constants.%.8e1
// CHECK:STDOUT:   %pattern_type.loc9_22.2 => constants.%pattern_type.5b1
// CHECK:STDOUT:   %return.param_patt.loc9_22.2 => constants.%return.param_patt.3b7
// CHECK:STDOUT:   %return.patt.loc9_22.2 => constants.%return.patt.0d7
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc9_22.1 => constants.%complete_type.f8a
// CHECK:STDOUT:   %require_complete.loc9_22.2 => constants.%complete_type.15f
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.35f
// CHECK:STDOUT:   %.loc9_22.9 => constants.%.434
// CHECK:STDOUT:   %Copy.lookup_impl_witness.loc9_22.3 => constants.%Copy.impl_witness.2b9
// CHECK:STDOUT:   %Copy.facet => constants.%Copy.facet.35a
// CHECK:STDOUT:   %Copy.WithSelf.Op.type => constants.%Copy.WithSelf.Op.type.0a9
// CHECK:STDOUT:   %.loc9_22.10 => constants.%.14c
// CHECK:STDOUT:   %impl.elem0.loc9_22.4 => constants.%Int.as.Copy.impl.Op.429
// CHECK:STDOUT:   %specific_impl_fn.loc9_22.3 => constants.%Int.as.Copy.impl.Op.specific_fn.e71
// CHECK:STDOUT:   %require_complete.loc9_22.3 => constants.%complete_type.fa7
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Pair.Both(constants.%i64) {
// CHECK:STDOUT:   %T => constants.%i64
// CHECK:STDOUT:   %pattern_type.loc9_22.1 => constants.%pattern_type.c0e
// CHECK:STDOUT:   %_.param_patt.loc9_22.3 => constants.%_.param_patt.e18
// CHECK:STDOUT:   %_.patt.loc9_22.3 => constants.%_.patt.3a8
// CHECK:STDOUT:   %Pair.loc9_22.1 => constants.%Pair.e38
// CHECK:STDOUT:   %.loc9_22.8 => constants.%.90f
// CHECK:STDOUT:   %pattern_type.loc9_22.2 => constants.%pattern_type.6b2
// CHECK:STDOUT:   %return.param_patt.loc9_22.2 => constants.%return.param_patt.092
// CHECK:STDOUT:   %return.patt.loc9_22.2 => constants.%return.patt.e8d
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc9_22.1 => constants.%complete_type.4a1
// CHECK:STDOUT:   %require_complete.loc9_22.2 => constants.%complete_type.f21
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.fc1
// CHECK:STDOUT:   %.loc9_22.9 => constants.%.d43
// CHECK:STDOUT:   %Copy.lookup_impl_witness.loc9_22.3 => constants.%Copy.impl_witness.705
// CHECK:STDOUT:   %Copy.facet => constants.%Copy.facet.46e
// CHECK:STDOUT:   %Copy.WithSelf.Op.type => constants.%Copy.WithSelf.Op.type.751
// CHECK:STDOUT:   %.loc9_22.10 => constants.%.85d
// CHECK:STDOUT:   %impl.elem0.loc9_22.4 => constants.%Int.as.Copy.impl.Op.7f0
// CHECK:STDOUT:   %specific_impl_fn.loc9_22.3 => constants.%Int.as.Copy.impl.Op.specific_fn.a7e
// CHECK:STDOUT:   %require_complete.loc9_22.3 => constants.%complete_type.062
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- mixed.carbon = $mixed
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen.e58: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %M.type: type = parameterized_class_name_type @M [concrete]
// CHECK:STDOUT:   %M.generic: %M.type = struct_value () [concrete]
// CHECK:STDOUT:   %M.115: type = class_type @M, @M(%T.d9f) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.e6836e.1: type = pattern_type %T.d9f [symbolic]
// CHECK:STDOUT:   %x.param_patt.488: %pattern_type.e6836e.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %x.patt.c5e: %pattern_type.e6836e.1 = wrapper_binding_pattern x, %x.param_patt.488 [symbolic]
// CHECK:STDOUT:   %y.param_patt.dea: %pattern_type.e6836e.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %y.patt.86c: %pattern_type.e6836e.1 = wrapper_binding_pattern y, %y.param_patt.dea [symbolic]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %u2: type = class_type @UInt, @UInt(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %require_complete.4b70cb.1: <witness> = require_complete_type %T.d9f [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.37b: <witness> = lookup_impl_witness %T.d9f, @Copy [symbolic]
// CHECK:STDOUT:   %tuple.type.39d: type = tuple_type (%T.d9f, %T.d9f) [symbolic]
// CHECK:STDOUT:   %.ff6: type = custom_layout_type {size=0, align=0, .Small@0: %tuple.type.294, .Big@0: %tuple.type.39d} [symbolic]
// CHECK:STDOUT:   %struct_type.discriminant.payload.7a1: type = struct_type {.discriminant: %u2, .payload: %.ff6} [symbolic]
// CHECK:STDOUT:   %complete_type.ba7: <witness> = complete_type_witness %struct_type.discriminant.payload.7a1 [symbolic]
// CHECK:STDOUT:   %struct_type.discriminant: type = struct_type {.discriminant: %u2} [concrete]
// CHECK:STDOUT:   %_.param_patt.477: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %_.patt.493: %pattern_type.d94 = wrapper_binding_pattern _, %_.param_patt.477 [concrete]
// CHECK:STDOUT:   %.e86: Core.Form = init_form %M.115 [symbolic]
// CHECK:STDOUT:   %pattern_type.0a7: type = pattern_type %M.115 [symbolic]
// CHECK:STDOUT:   %return.param_patt.d91: %pattern_type.0a7 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.bdb: %pattern_type.0a7 = return_slot_pattern %return.param_patt.d91, %M.115 [symbolic]
// CHECK:STDOUT:   %M.Small.type.968: type = fn_type @M.Small, @M(%T.d9f) [symbolic]
// CHECK:STDOUT:   %M.Small.15f: %M.Small.type.968 = struct_value () [symbolic]
// CHECK:STDOUT:   %u2.builtin: type = int_type unsigned, %int_2.ecc [concrete]
// CHECK:STDOUT:   %require_complete.d0a: <witness> = require_complete_type %M.115 [symbolic]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.173: type = facet_type <@ImplicitAs, @ImplicitAs(%u2)> [concrete]
// CHECK:STDOUT:   %To.586: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.0b3: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.7d7, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.573: %ImplicitAs.type.173 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.0b3) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.824: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u2, %ImplicitAs.facet.573) [concrete]
// CHECK:STDOUT:   %.14a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.824, %ImplicitAs.facet.573 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.548: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.a33: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.548 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.950: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.a33 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.a33, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %bound_method.afa: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121 [concrete]
// CHECK:STDOUT:   %int_0.fdb: %u2 = int_value 0 [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn.e71: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %_.param_patt.79b: %pattern_type.e6836e.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %_.patt.2a8: %pattern_type.e6836e.1 = wrapper_binding_pattern _, %_.param_patt.79b [symbolic]
// CHECK:STDOUT:   %M.Big.type.140: type = fn_type @M.Big, @M(%T.d9f) [symbolic]
// CHECK:STDOUT:   %M.Big.dbf: %M.Big.type.140 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.d97: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.a33 [concrete]
// CHECK:STDOUT:   %bound_method.b18: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121 [concrete]
// CHECK:STDOUT:   %int_1.cd4: %u2 = int_value 1 [concrete]
// CHECK:STDOUT:   %Copy.facet.b0f: %Copy.type = facet_value %T.d9f, (%Copy.lookup_impl_witness.37b) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.d11: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.b0f) [symbolic]
// CHECK:STDOUT:   %.f1c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.d11, %Copy.facet.b0f [symbolic]
// CHECK:STDOUT:   %impl.elem0.989: %.f1c = impl_witness_access %Copy.lookup_impl_witness.37b, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.8fe: <specific function> = specific_impl_function %impl.elem0.989, @Copy.WithSelf.Op(%Copy.facet.b0f) [symbolic]
// CHECK:STDOUT:   %require_complete.b1a: <witness> = require_complete_type %tuple.type.39d [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9ae: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.a33 [concrete]
// CHECK:STDOUT:   %bound_method.7e5: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121 [concrete]
// CHECK:STDOUT:   %int_2.830: %u2 = int_value 2 [concrete]
// CHECK:STDOUT:   %struct: %struct_type.discriminant = struct_value (%int_2.830) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.d31: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.97e: %UInt.as.Copy.impl.Op.type.d31 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.655: <witness> = impl_witness imports.%Copy.impl_witness_table.bb0, @UInt.as.Copy.impl(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %Copy.facet.452: %Copy.type = facet_value %u2, (%Copy.impl_witness.655) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.b47: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.452) [concrete]
// CHECK:STDOUT:   %.15f: type = fn_type_with_self_type %Copy.WithSelf.Op.type.b47, %Copy.facet.452 [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.406: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.8e1: %UInt.as.Copy.impl.Op.type.406 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.bound: <bound method> = bound_method %int_2.830, %UInt.as.Copy.impl.Op.8e1 [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %UInt.as.Copy.impl.Op.8e1, @UInt.as.Copy.impl.Op(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %bound_method.0e8: <bound method> = bound_method %int_2.830, %UInt.as.Copy.impl.Op.specific_fn [concrete]
// CHECK:STDOUT:   %uninit.166: %.ff6 = uninitialized_value [symbolic]
// CHECK:STDOUT:   %M.val.bdf: %M.115 = struct_value (%int_2.830, %uninit.166) [symbolic]
// CHECK:STDOUT:   %.e5c: ref %M.115 = temporary invalid, %M.val.bdf [symbolic]
// CHECK:STDOUT:   %int_8: Core.IntLiteral = int_value 8 [concrete]
// CHECK:STDOUT:   %i8: type = class_type @Int, @Int(%int_8) [concrete]
// CHECK:STDOUT:   %M.a33: type = class_type @M, @M(%i8) [concrete]
// CHECK:STDOUT:   %pattern_type.6b7: type = pattern_type %M.a33 [concrete]
// CHECK:STDOUT:   %m.param_patt.498: %pattern_type.6b7 = value_param_pattern [concrete]
// CHECK:STDOUT:   %m.patt.777: %pattern_type.6b7 = wrapper_binding_pattern m, %m.param_patt.498 [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F8.type: type = fn_type @F8 [concrete]
// CHECK:STDOUT:   %F8: %F8.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.060: type = pattern_type %i8 [concrete]
// CHECK:STDOUT:   %x.param_patt.f3d: %pattern_type.060 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.293: %pattern_type.060 = wrapper_binding_pattern x, %x.param_patt.f3d [concrete]
// CHECK:STDOUT:   %y.param_patt.2c8: %pattern_type.060 = value_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt.96e: %pattern_type.060 = wrapper_binding_pattern y, %y.param_patt.2c8 [concrete]
// CHECK:STDOUT:   %i8.builtin: type = int_type signed, %int_8 [concrete]
// CHECK:STDOUT:   %complete_type.58c: <witness> = complete_type_witness %i8.builtin [concrete]
// CHECK:STDOUT:   %tuple.type.934: type = tuple_type (%i8, %i8) [concrete]
// CHECK:STDOUT:   %.8f3: type = custom_layout_type {size=4, align=4, .Small@0: %tuple.type.294, .Big@0: %tuple.type.934} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.68f: type = struct_type {.discriminant: %u2, .payload: %.8f3} [concrete]
// CHECK:STDOUT:   %complete_type.275: <witness> = complete_type_witness %struct_type.discriminant.payload.68f [concrete]
// CHECK:STDOUT:   %M.Small.type.e1b: type = fn_type @M.Small, @M(%i8) [concrete]
// CHECK:STDOUT:   %M.Small.c33: %M.Small.type.e1b = struct_value () [concrete]
// CHECK:STDOUT:   %M.Big.type.82f: type = fn_type @M.Big, @M(%i8) [concrete]
// CHECK:STDOUT:   %M.Big.a84: %M.Big.type.82f = struct_value () [concrete]
// CHECK:STDOUT:   %uninit.a54: %.8f3 = uninitialized_value [concrete]
// CHECK:STDOUT:   %M.val.eca: %M.a33 = struct_value (%int_2.830, %uninit.a54) [concrete]
// CHECK:STDOUT:   %.b20: ref %M.a33 = temporary invalid, %M.val.eca [concrete]
// CHECK:STDOUT:   %EqWith.type.ca6: type = facet_type <@EqWith, @EqWith(%u2)> [concrete]
// CHECK:STDOUT:   %M.5b4: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.002: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%N, %M.5b4) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.65a: %UInt.as.EqWith.impl.Equal.type.002 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.edc: <witness> = impl_witness imports.%EqWith.impl_witness_table.fe4, @UInt.as.EqWith.impl.b90(%int_2.ecc, %int_2.ecc) [concrete]
// CHECK:STDOUT:   %EqWith.facet.d50: %EqWith.type.ca6 = facet_value %u2, (%EqWith.impl_witness.edc) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.28b: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u2, %EqWith.facet.d50) [concrete]
// CHECK:STDOUT:   %.e0c: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.28b, %EqWith.facet.d50 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.663: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%int_2.ecc, %int_2.ecc) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.3d0: %UInt.as.EqWith.impl.Equal.type.663 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_2.830, %UInt.as.EqWith.impl.Equal.3d0 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.5fc: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.3d0, @UInt.as.EqWith.impl.Equal.1(%int_2.ecc, %int_2.ecc) [concrete]
// CHECK:STDOUT:   %bound_method.23f: <bound method> = bound_method %int_2.830, %UInt.as.EqWith.impl.Equal.specific_fn.5fc [concrete]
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
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %M.312: type = class_type @M, @M(%i64) [concrete]
// CHECK:STDOUT:   %pattern_type.b71: type = pattern_type %M.312 [concrete]
// CHECK:STDOUT:   %m.param_patt.3c0: %pattern_type.b71 = value_param_pattern [concrete]
// CHECK:STDOUT:   %m.patt.16e: %pattern_type.b71 = wrapper_binding_pattern m, %m.param_patt.3c0 [concrete]
// CHECK:STDOUT:   %F64.type: type = fn_type @F64 [concrete]
// CHECK:STDOUT:   %F64: %F64.type = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.c0e: type = pattern_type %i64 [concrete]
// CHECK:STDOUT:   %x.param_patt.af9: %pattern_type.c0e = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.3ca: %pattern_type.c0e = wrapper_binding_pattern x, %x.param_patt.af9 [concrete]
// CHECK:STDOUT:   %y.param_patt.000: %pattern_type.c0e = value_param_pattern [concrete]
// CHECK:STDOUT:   %y.patt.c1e: %pattern_type.c0e = wrapper_binding_pattern y, %y.param_patt.000 [concrete]
// CHECK:STDOUT:   %i64.builtin: type = int_type signed, %int_64 [concrete]
// CHECK:STDOUT:   %complete_type.4a1: <witness> = complete_type_witness %i64.builtin [concrete]
// CHECK:STDOUT:   %tuple.type.fc1: type = tuple_type (%i64, %i64) [concrete]
// CHECK:STDOUT:   %.7c1: type = custom_layout_type {size=16, align=8, .Small@0: %tuple.type.294, .Big@0: %tuple.type.fc1} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.662: type = struct_type {.discriminant: %u2, .payload: %.7c1} [concrete]
// CHECK:STDOUT:   %complete_type.a93: <witness> = complete_type_witness %struct_type.discriminant.payload.662 [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.705: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %M.Small.type.f3d: type = fn_type @M.Small, @M(%i64) [concrete]
// CHECK:STDOUT:   %M.Small.c8a: %M.Small.type.f3d = struct_value () [concrete]
// CHECK:STDOUT:   %M.Big.type.941: type = fn_type @M.Big, @M(%i64) [concrete]
// CHECK:STDOUT:   %M.Big.4bc: %M.Big.type.941 = struct_value () [concrete]
// CHECK:STDOUT:   %uninit.653: %.7c1 = uninitialized_value [concrete]
// CHECK:STDOUT:   %M.val.d8b: %M.312 = struct_value (%int_2.830, %uninit.653) [concrete]
// CHECK:STDOUT:   %.4d1: ref %M.312 = temporary invalid, %M.val.d8b [concrete]
// CHECK:STDOUT:   %Run.type: type = fn_type @Run [concrete]
// CHECK:STDOUT:   %Run: %Run.type = struct_value () [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.6b7 = value_binding_pattern s [concrete]
// CHECK:STDOUT:   %.488: Core.Form = init_form %M.a33 [concrete]
// CHECK:STDOUT:   %return.param_patt.475: %pattern_type.6b7 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.d8a: %pattern_type.6b7 = return_slot_pattern %return.param_patt.475, %M.a33 [concrete]
// CHECK:STDOUT:   %M.Small.specific_fn: <specific function> = specific_function %M.Small.c33, @M.Small(%i8) [concrete]
// CHECK:STDOUT:   %b.patt.52d: %pattern_type.b71 = value_binding_pattern b [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %int_4.0c1: Core.IntLiteral = int_value 4 [concrete]
// CHECK:STDOUT:   %_.param_patt.e18: %pattern_type.c0e = value_param_pattern [concrete]
// CHECK:STDOUT:   %_.patt.3a8: %pattern_type.c0e = wrapper_binding_pattern _, %_.param_patt.e18 [concrete]
// CHECK:STDOUT:   %.c6a: Core.Form = init_form %M.312 [concrete]
// CHECK:STDOUT:   %return.param_patt.627: %pattern_type.b71 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.534: %pattern_type.b71 = return_slot_pattern %return.param_patt.627, %M.312 [concrete]
// CHECK:STDOUT:   %M.Big.specific_fn: <specific function> = specific_function %M.Big.4bc, @M.Big(%i64) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.5a6: type = facet_type <@ImplicitAs, @ImplicitAs(%i64)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.352: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_64) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.864: %ImplicitAs.type.5a6 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.352) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.6b9: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i64, %ImplicitAs.facet.864) [concrete]
// CHECK:STDOUT:   %.b6d: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.6b9, %ImplicitAs.facet.864 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.125: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_64) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.125 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.a72: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_64) [concrete]
// CHECK:STDOUT:   %bound_method.2a1: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87 [concrete]
// CHECK:STDOUT:   %int_3.dc6: %i64 = int_value 3 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5f4: <bound method> = bound_method %int_4.0c1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.44e [concrete]
// CHECK:STDOUT:   %bound_method.bb4: <bound method> = bound_method %int_4.0c1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87 [concrete]
// CHECK:STDOUT:   %int_4.ff1: %i64 = int_value 4 [concrete]
// CHECK:STDOUT:   %AddWith.type.5d6: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.bd5: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.05a(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.339: %Int.as.AddWith.impl.Op.type.bd5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.2: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %U.51d: %ImplicitAs.type.7163d0.2 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.abf: <witness> = impl_witness imports.%AddWith.impl_witness_table.f9e, @Int.as.AddWith.impl.05a(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.facet.c42: %AddWith.type.5d6 = facet_value %i32, (%AddWith.impl_witness.abf) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.471: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.c42) [concrete]
// CHECK:STDOUT:   %.1f1: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.471, %AddWith.facet.c42 [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.85f: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.05a(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.e4c: %Int.as.AddWith.impl.Op.type.85f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.453: <specific function> = specific_function %Int.as.AddWith.impl.Op.e4c, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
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
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.93f: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.7df: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %complete_type.062: <witness> = complete_type_witness %tuple.type.fc1 [concrete]
// CHECK:STDOUT:   %Copy.facet.46e: %Copy.type = facet_value %i64, (%Copy.impl_witness.705) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.751: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.46e) [concrete]
// CHECK:STDOUT:   %.85d: type = fn_type_with_self_type %Copy.WithSelf.Op.type.751, %Copy.facet.46e [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.49e: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_64) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.7f0: %Int.as.Copy.impl.Op.type.49e = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn.a7e: <specific function> = specific_function %Int.as.Copy.impl.Op.7f0, @Int.as.Copy.impl.Op(%int_64) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.6b52: @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op.type (%UInt.as.Copy.impl.Op.type.d31) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op (constants.%UInt.as.Copy.impl.Op.97e)]
// CHECK:STDOUT:   %Copy.impl_witness_table.bb0 = impl_witness_table (%Core.import_ref.6b52), @UInt.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT:   %Core.import_ref.6f5a: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5a), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.770450.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.622: @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.bd5) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.339)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.f9e = impl_witness_table (%Core.import_ref.770450.1, %Core.import_ref.622), @Int.as.AddWith.impl.05a [concrete]
// CHECK:STDOUT:   %Core.import_ref.770450.5 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.62c: @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.type.2 (%Int.as.SubWith.impl.Op.type.71af51.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.2 (constants.%Int.as.SubWith.impl.Op.e9451c.1)]
// CHECK:STDOUT:   %SubWith.impl_witness_table.cfe = impl_witness_table (%Core.import_ref.770450.5, %Core.import_ref.62c), @Int.as.SubWith.impl.393 [concrete]
// CHECK:STDOUT:   %Core.Op.21a: @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.type.1 (%Int.as.SubWith.impl.Op.type.71af51.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.1 (constants.%Int.as.SubWith.impl.Op.e9451c.2)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %M.Small.decl: @M.%M.Small.type (%M.Small.type.968) = fn_decl @M.Small [symbolic = @M.%M.Small (constants.%M.Small.15f)] {
// CHECK:STDOUT:     %_.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%_.param_patt.477]
// CHECK:STDOUT:     %_.patt: %pattern_type.d94 = wrapper_binding_pattern _, %_.param_patt [concrete = constants.%_.patt.493]
// CHECK:STDOUT:     %return.param_patt.loc9_19.1: @M.Small.%pattern_type (%pattern_type.0a7) = out_param_pattern [symbolic = %return.param_patt.loc9_19.2 (constants.%return.param_patt.d91)]
// CHECK:STDOUT:     %return.patt.loc9_19.1: @M.Small.%pattern_type (%pattern_type.0a7) = return_slot_pattern %return.param_patt.loc9_19.1, %M.loc9_19.2 [symbolic = %return.patt.loc9_19.2 (constants.%return.patt.bdb)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %M.loc9_19.2: type = class_type @M, @M(constants.%T.d9f) [symbolic = %M.loc9_19.1 (constants.%M.115)]
// CHECK:STDOUT:     %.loc9_19.11: Core.Form = init_form %M.loc9_19.2 [symbolic = %.loc9_19.9 (constants.%.e86)]
// CHECK:STDOUT:     %_.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %_: %i32 = wrapper_binding _, %_.param
// CHECK:STDOUT:     %return.param: ref @M.Small.%M.loc9_19.1 (%M.115) = out_param call_param1
// CHECK:STDOUT:     %return: ref @M.Small.%M.loc9_19.1 (%M.115) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %M.Big.decl: @M.%M.Big.type (%M.Big.type.140) = fn_decl @M.Big [symbolic = @M.%M.Big (constants.%M.Big.dbf)] {
// CHECK:STDOUT:     %_.param_patt.loc9_19.1: @M.Big.%pattern_type.loc9_19.1 (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %_.param_patt.loc9_19.3 (constants.%_.param_patt.79b)]
// CHECK:STDOUT:     %_.patt.loc9_19.1: @M.Big.%pattern_type.loc9_19.1 (%pattern_type.e6836e.1) = wrapper_binding_pattern _, %_.param_patt.loc9_19.1 [symbolic = %_.patt.loc9_19.3 (constants.%_.patt.2a8)]
// CHECK:STDOUT:     %_.param_patt.loc9_19.2: @M.Big.%pattern_type.loc9_19.1 (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %_.param_patt.loc9_19.3 (constants.%_.param_patt.79b)]
// CHECK:STDOUT:     %_.patt.loc9_19.2: @M.Big.%pattern_type.loc9_19.1 (%pattern_type.e6836e.1) = wrapper_binding_pattern _, %_.param_patt.loc9_19.2 [symbolic = %_.patt.loc9_19.3 (constants.%_.patt.2a8)]
// CHECK:STDOUT:     %return.param_patt.loc9_19.1: @M.Big.%pattern_type.loc9_19.2 (%pattern_type.0a7) = out_param_pattern [symbolic = %return.param_patt.loc9_19.2 (constants.%return.param_patt.d91)]
// CHECK:STDOUT:     %return.patt.loc9_19.1: @M.Big.%pattern_type.loc9_19.2 (%pattern_type.0a7) = return_slot_pattern %return.param_patt.loc9_19.1, %M.loc9_19.2 [symbolic = %return.patt.loc9_19.2 (constants.%return.patt.bdb)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %M.loc9_19.2: type = class_type @M, @M(constants.%T.d9f) [symbolic = %M.loc9_19.1 (constants.%M.115)]
// CHECK:STDOUT:     %.loc9_19.11: Core.Form = init_form %M.loc9_19.2 [symbolic = %.loc9_19.8 (constants.%.e86)]
// CHECK:STDOUT:     %_.param.loc9_19.1: @M.Big.%T (%T.d9f) = value_param call_param0
// CHECK:STDOUT:     %_.loc9_19.1: @M.Big.%T (%T.d9f) = wrapper_binding _, %_.param.loc9_19.1
// CHECK:STDOUT:     %_.param.loc9_19.2: @M.Big.%T (%T.d9f) = value_param call_param1
// CHECK:STDOUT:     %_.loc9_19.2: @M.Big.%T (%T.d9f) = wrapper_binding _, %_.param.loc9_19.2
// CHECK:STDOUT:     %return.param: ref @M.Big.%M.loc9_19.1 (%M.115) = out_param call_param2
// CHECK:STDOUT:     %return: ref @M.Big.%M.loc9_19.1 (%M.115) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %M.decl: %M.type = class_decl @M [concrete = constants.%M.generic] {
// CHECK:STDOUT:     %T.patt.loc9_11.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc9_11.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc9_13.1: type = splice_block %.loc9_13.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %.loc9_13.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc9_11.2: type = symbolic_binding T, 0 [symbolic = %T.loc9_11.1 (constants.%T.d9f)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %F8.decl: %F8.type = fn_decl @F8 [concrete = constants.%F8] {
// CHECK:STDOUT:     %m.param_patt: %pattern_type.6b7 = value_param_pattern [concrete = constants.%m.param_patt.498]
// CHECK:STDOUT:     %m.patt: %pattern_type.6b7 = wrapper_binding_pattern m, %m.param_patt [concrete = constants.%m.patt.777]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc15_20: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %m.param: %M.a33 = value_param call_param0
// CHECK:STDOUT:     %.loc15_14: type = splice_block %M [concrete = constants.%M.a33] {
// CHECK:STDOUT:       %M.ref: %M.type = name_ref M, file.%M.decl [concrete = constants.%M.generic]
// CHECK:STDOUT:       %i8: type = type_literal constants.%i8 [concrete = constants.%i8]
// CHECK:STDOUT:       %M: type = class_type @M, @M(constants.%i8) [concrete = constants.%M.a33]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %m: %M.a33 = wrapper_binding m, %m.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %F64.decl: %F64.type = fn_decl @F64 [concrete = constants.%F64] {
// CHECK:STDOUT:     %m.param_patt: %pattern_type.b71 = value_param_pattern [concrete = constants.%m.param_patt.3c0]
// CHECK:STDOUT:     %m.patt: %pattern_type.b71 = wrapper_binding_pattern m, %m.param_patt [concrete = constants.%m.patt.16e]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc22_22: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %m.param: %M.312 = value_param call_param0
// CHECK:STDOUT:     %.loc22_16: type = splice_block %M [concrete = constants.%M.312] {
// CHECK:STDOUT:       %M.ref: %M.type = name_ref M, file.%M.decl [concrete = constants.%M.generic]
// CHECK:STDOUT:       %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:       %M: type = class_type @M, @M(constants.%i64) [concrete = constants.%M.312]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %m: %M.312 = wrapper_binding m, %m.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Run.decl: %Run.type = fn_decl @Run [concrete = constants.%Run] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc29: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @M(%T.loc9_11.2: type) {
// CHECK:STDOUT:   %T.patt.loc9_11.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc9_11.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc9_11.1: type = symbolic_binding T, 0 [symbolic = %T.loc9_11.1 (constants.%T.d9f)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc9_11.1 [symbolic = %pattern_type (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %x.param_patt: @M.%pattern_type (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %x.param_patt (constants.%x.param_patt.488)]
// CHECK:STDOUT:   %x.patt: @M.%pattern_type (%pattern_type.e6836e.1) = wrapper_binding_pattern x, %x.param_patt [symbolic = %x.patt (constants.%x.patt.c5e)]
// CHECK:STDOUT:   %y.param_patt: @M.%pattern_type (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %y.param_patt (constants.%y.param_patt.dea)]
// CHECK:STDOUT:   %y.patt: @M.%pattern_type (%pattern_type.e6836e.1) = wrapper_binding_pattern y, %y.param_patt [symbolic = %y.patt (constants.%y.patt.86c)]
// CHECK:STDOUT:   %require_complete.loc11: <witness> = require_complete_type %T.loc9_11.1 [symbolic = %require_complete.loc11 (constants.%require_complete.4b70cb.1)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T.loc9_11.1, %T.loc9_11.1) [symbolic = %tuple.type (constants.%tuple.type.39d)]
// CHECK:STDOUT:   %.loc13_1.14: type = custom_layout_type {size=0, align=0, .Small@0: %tuple.type.294, .Big@0: @M.%tuple.type (%tuple.type.39d)} [symbolic = %.loc13_1.14 (constants.%.ff6)]
// CHECK:STDOUT:   %struct_type.discriminant.payload: type = struct_type {.discriminant: %u2, .payload: @M.%.loc13_1.14 (%.ff6)} [symbolic = %struct_type.discriminant.payload (constants.%struct_type.discriminant.payload.7a1)]
// CHECK:STDOUT:   %complete_type.loc13_1.2: <witness> = complete_type_witness %struct_type.discriminant.payload [symbolic = %complete_type.loc13_1.2 (constants.%complete_type.ba7)]
// CHECK:STDOUT:   %M.Small.type: type = fn_type @M.Small, @M(%T.loc9_11.1) [symbolic = %M.Small.type (constants.%M.Small.type.968)]
// CHECK:STDOUT:   %M.Small: @M.%M.Small.type (%M.Small.type.968) = struct_value () [symbolic = %M.Small (constants.%M.Small.15f)]
// CHECK:STDOUT:   %M.Big.type: type = fn_type @M.Big, @M(%T.loc9_11.1) [symbolic = %M.Big.type (constants.%M.Big.type.140)]
// CHECK:STDOUT:   %M.Big: @M.%M.Big.type (%M.Big.type.140) = struct_value () [symbolic = %M.Big (constants.%M.Big.dbf)]
// CHECK:STDOUT:   %M: type = class_type @M, @M(%T.loc9_11.1) [symbolic = %M (constants.%M.115)]
// CHECK:STDOUT:   %require_complete.loc13: <witness> = require_complete_type %M [symbolic = %require_complete.loc13 (constants.%require_complete.d0a)]
// CHECK:STDOUT:   %uninit.loc13_1.2: @M.%.loc13_1.14 (%.ff6) = uninitialized_value [symbolic = %uninit.loc13_1.2 (constants.%uninit.166)]
// CHECK:STDOUT:   %M.val: @M.%M (%M.115) = struct_value (constants.%int_2.830, %uninit.loc13_1.2) [symbolic = %M.val (constants.%M.val.bdf)]
// CHECK:STDOUT:   %.loc13_1.15: ref @M.%M (%M.115) = temporary invalid, %M.val [symbolic = %.loc13_1.15 (constants.%.e5c)]
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     %a.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %a: %i32 = wrapper_binding a, %a.param
// CHECK:STDOUT:     %x.param: @M.%T.loc9_11.1 (%T.d9f) = value_param call_param0
// CHECK:STDOUT:     %T.ref.loc11_10: type = name_ref T, %T.loc9_11.2 [symbolic = %T.loc9_11.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %x: @M.%T.loc9_11.1 (%T.d9f) = wrapper_binding x, %x.param
// CHECK:STDOUT:     %y.param: @M.%T.loc9_11.1 (%T.d9f) = value_param call_param1
// CHECK:STDOUT:     %T.ref.loc11_16: type = name_ref T, %T.loc9_11.2 [symbolic = %T.loc9_11.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %y: @M.%T.loc9_11.1 (%T.d9f) = wrapper_binding y, %y.param
// CHECK:STDOUT:     %.loc13_1.1: type = custom_layout_type {size=0, align=0, .Small@0: %tuple.type.294, .Big@0: %tuple.type.39d} [symbolic = %.loc13_1.14 (constants.%.ff6)]
// CHECK:STDOUT:     %complete_type.loc13_1.1: <witness> = complete_type_witness constants.%struct_type.discriminant.payload.7a1 [symbolic = %complete_type.loc13_1.2 (constants.%complete_type.ba7)]
// CHECK:STDOUT:     %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:     %impl.elem0.loc13_1.1: %.14a = impl_witness_access constants.%ImplicitAs.impl_witness.0b3, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.a33]
// CHECK:STDOUT:     %bound_method.loc13_1.1: <bound method> = bound_method %int_2, %impl.elem0.loc13_1.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9ae]
// CHECK:STDOUT:     %specific_fn.loc13_1.1: <specific function> = specific_function %impl.elem0.loc13_1.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121]
// CHECK:STDOUT:     %bound_method.loc13_1.2: <bound method> = bound_method %int_2, %specific_fn.loc13_1.1 [concrete = constants.%bound_method.7e5]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u2 = call %bound_method.loc13_1.2(%int_2) [concrete = constants.%int_2.830]
// CHECK:STDOUT:     %.loc13_1.2: %u2 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_2.830]
// CHECK:STDOUT:     %.loc13_1.3: %u2 = converted %int_2, %.loc13_1.2 [concrete = constants.%int_2.830]
// CHECK:STDOUT:     %.loc13_1.4: %struct_type.discriminant = struct_literal (%.loc13_1.3) [concrete = constants.%struct]
// CHECK:STDOUT:     %impl.elem0.loc13_1.2: %.15f = impl_witness_access constants.%Copy.impl_witness.655, element0 [concrete = constants.%UInt.as.Copy.impl.Op.8e1]
// CHECK:STDOUT:     %bound_method.loc13_1.3: <bound method> = bound_method %.loc13_1.3, %impl.elem0.loc13_1.2 [concrete = constants.%UInt.as.Copy.impl.Op.bound]
// CHECK:STDOUT:     %specific_fn.loc13_1.2: <specific function> = specific_function %impl.elem0.loc13_1.2, @UInt.as.Copy.impl.Op(constants.%int_2.ecc) [concrete = constants.%UInt.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc13_1.4: <bound method> = bound_method %.loc13_1.3, %specific_fn.loc13_1.2 [concrete = constants.%bound_method.0e8]
// CHECK:STDOUT:     %UInt.as.Copy.impl.Op.call: init %u2 = call %bound_method.loc13_1.4(%.loc13_1.3) [concrete = constants.%int_2.830]
// CHECK:STDOUT:     %.loc13_1.5: ref @M.%M (%M.115) = temporary_storage
// CHECK:STDOUT:     %.loc13_1.6: ref %u2 = class_element_access %.loc13_1.5, element0
// CHECK:STDOUT:     %.loc13_1.7: init %u2 to %.loc13_1.6 = in_place_init %UInt.as.Copy.impl.Op.call [concrete = constants.%int_2.830]
// CHECK:STDOUT:     %.loc13_1.8: ref @M.%.loc13_1.14 (%.ff6) = class_element_access %.loc13_1.5, element1
// CHECK:STDOUT:     %uninit.loc13_1.1: @M.%.loc13_1.14 (%.ff6) = uninitialized_value [symbolic = %uninit.loc13_1.2 (constants.%uninit.166)]
// CHECK:STDOUT:     %.loc13_1.9: init @M.%.loc13_1.14 (%.ff6) to %.loc13_1.8 = in_place_init %uninit.loc13_1.1 [symbolic = %uninit.loc13_1.2 (constants.%uninit.166)]
// CHECK:STDOUT:     %.loc13_1.10: init @M.%M (%M.115) to %.loc13_1.5 = class_init (%.loc13_1.7, %.loc13_1.9) [symbolic = %M.val (constants.%M.val.bdf)]
// CHECK:STDOUT:     %.loc13_1.11: init @M.%M (%M.115) = converted %.loc13_1.4, %.loc13_1.10 [symbolic = %M.val (constants.%M.val.bdf)]
// CHECK:STDOUT:     %.loc13_1.12: ref @M.%M (%M.115) = temporary %.loc13_1.5, %.loc13_1.11 [symbolic = %.loc13_1.15 (constants.%.e5c)]
// CHECK:STDOUT:     %.loc13_1.13: @M.%M (%M.115) = acquire_value %.loc13_1.12 [symbolic = %M.val (constants.%M.val.bdf)]
// CHECK:STDOUT:     %None: @M.%M (%M.115) = alias_binding None, %.loc13_1.13 [symbolic = %M.val (constants.%M.val.bdf)]
// CHECK:STDOUT:     complete_type_witness = %complete_type.loc13_1.1
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%M.115
// CHECK:STDOUT:     .T = <poisoned>
// CHECK:STDOUT:     .Small = generated.%M.Small.decl
// CHECK:STDOUT:     .Big = generated.%M.Big.decl
// CHECK:STDOUT:     .None = %None
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_15.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_15.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @M.Small(@M.%T.loc9_11.2: type) {
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0 [symbolic = %T (constants.%T.d9f)]
// CHECK:STDOUT:   %M.loc9_19.1: type = class_type @M, @M(%T) [symbolic = %M.loc9_19.1 (constants.%M.115)]
// CHECK:STDOUT:   %.loc9_19.9: Core.Form = init_form %M.loc9_19.1 [symbolic = %.loc9_19.9 (constants.%.e86)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %M.loc9_19.1 [symbolic = %pattern_type (constants.%pattern_type.0a7)]
// CHECK:STDOUT:   %return.param_patt.loc9_19.2: @M.Small.%pattern_type (%pattern_type.0a7) = out_param_pattern [symbolic = %return.param_patt.loc9_19.2 (constants.%return.param_patt.d91)]
// CHECK:STDOUT:   %return.patt.loc9_19.2: @M.Small.%pattern_type (%pattern_type.0a7) = return_slot_pattern %return.param_patt.loc9_19.2, %M.loc9_19.1 [symbolic = %return.patt.loc9_19.2 (constants.%return.patt.bdb)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %M.loc9_19.1 [symbolic = %require_complete (constants.%require_complete.d0a)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T, %T) [symbolic = %tuple.type (constants.%tuple.type.39d)]
// CHECK:STDOUT:   %.loc9_19.10: type = custom_layout_type {size=0, align=0, .Small@0: %tuple.type.294, .Big@0: @M.Small.%tuple.type (%tuple.type.39d)} [symbolic = %.loc9_19.10 (constants.%.ff6)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%_.param: %i32) -> out %return.param: @M.Small.%M.loc9_19.1 (%M.115) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %.loc9_19.1: ref %u2 = class_element_access %return.param, element0
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0.loc9_19.1: %.14a = impl_witness_access constants.%ImplicitAs.impl_witness.0b3, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.a33]
// CHECK:STDOUT:     %bound_method.loc9_19.1: <bound method> = bound_method %int_0, %impl.elem0.loc9_19.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.950]
// CHECK:STDOUT:     %specific_fn.loc9_19.1: <specific function> = specific_function %impl.elem0.loc9_19.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121]
// CHECK:STDOUT:     %bound_method.loc9_19.2: <bound method> = bound_method %int_0, %specific_fn.loc9_19.1 [concrete = constants.%bound_method.afa]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u2 = call %bound_method.loc9_19.2(%int_0) [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:     %.loc9_19.2: init %u2 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:     %.loc9_19.3: init %u2 to %.loc9_19.1 = in_place_init %.loc9_19.2 [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:     %.loc9_19.4: ref @M.Small.%.loc9_19.10 (%.ff6) = class_element_access %return.param, element1
// CHECK:STDOUT:     %.loc9_19.5: ref %tuple.type.294 = class_element_access %.loc9_19.4, element0
// CHECK:STDOUT:     %.loc10_16.1: %tuple.type.294 = tuple_literal (%_.param)
// CHECK:STDOUT:     %impl.elem0.loc9_19.2: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:     %bound_method.loc9_19.3: <bound method> = bound_method %_.param, %impl.elem0.loc9_19.2
// CHECK:STDOUT:     %specific_fn.loc9_19.2: <specific function> = specific_function %impl.elem0.loc9_19.2, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn.e71]
// CHECK:STDOUT:     %bound_method.loc9_19.4: <bound method> = bound_method %_.param, %specific_fn.loc9_19.2
// CHECK:STDOUT:     %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc9_19.4(%_.param)
// CHECK:STDOUT:     %.loc10_16.2: init %tuple.type.294 to %.loc9_19.5 = tuple_init (%Int.as.Copy.impl.Op.call)
// CHECK:STDOUT:     %.loc9_19.6: init %tuple.type.294 = converted %.loc10_16.1, %.loc10_16.2
// CHECK:STDOUT:     %.loc9_19.7: init %tuple.type.294 to %.loc9_19.5 = in_place_init %.loc9_19.6
// CHECK:STDOUT:     %.loc9_19.8: init @M.Small.%M.loc9_19.1 (%M.115) to %return.param = class_init (%.loc9_19.3, %.loc9_19.7)
// CHECK:STDOUT:     return %.loc9_19.8 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @M.Big(@M.%T.loc9_11.2: type) {
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0 [symbolic = %T (constants.%T.d9f)]
// CHECK:STDOUT:   %pattern_type.loc9_19.1: type = pattern_type %T [symbolic = %pattern_type.loc9_19.1 (constants.%pattern_type.e6836e.1)]
// CHECK:STDOUT:   %_.param_patt.loc9_19.3: @M.Big.%pattern_type.loc9_19.1 (%pattern_type.e6836e.1) = value_param_pattern [symbolic = %_.param_patt.loc9_19.3 (constants.%_.param_patt.79b)]
// CHECK:STDOUT:   %_.patt.loc9_19.3: @M.Big.%pattern_type.loc9_19.1 (%pattern_type.e6836e.1) = wrapper_binding_pattern _, %_.param_patt.loc9_19.3 [symbolic = %_.patt.loc9_19.3 (constants.%_.patt.2a8)]
// CHECK:STDOUT:   %M.loc9_19.1: type = class_type @M, @M(%T) [symbolic = %M.loc9_19.1 (constants.%M.115)]
// CHECK:STDOUT:   %.loc9_19.8: Core.Form = init_form %M.loc9_19.1 [symbolic = %.loc9_19.8 (constants.%.e86)]
// CHECK:STDOUT:   %pattern_type.loc9_19.2: type = pattern_type %M.loc9_19.1 [symbolic = %pattern_type.loc9_19.2 (constants.%pattern_type.0a7)]
// CHECK:STDOUT:   %return.param_patt.loc9_19.2: @M.Big.%pattern_type.loc9_19.2 (%pattern_type.0a7) = out_param_pattern [symbolic = %return.param_patt.loc9_19.2 (constants.%return.param_patt.d91)]
// CHECK:STDOUT:   %return.patt.loc9_19.2: @M.Big.%pattern_type.loc9_19.2 (%pattern_type.0a7) = return_slot_pattern %return.param_patt.loc9_19.2, %M.loc9_19.1 [symbolic = %return.patt.loc9_19.2 (constants.%return.patt.bdb)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc9_19.1: <witness> = require_complete_type %T [symbolic = %require_complete.loc9_19.1 (constants.%require_complete.4b70cb.1)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T, %T) [symbolic = %tuple.type (constants.%tuple.type.39d)]
// CHECK:STDOUT:   %.loc9_19.9: type = custom_layout_type {size=0, align=0, .Small@0: %tuple.type.294, .Big@0: @M.Big.%tuple.type (%tuple.type.39d)} [symbolic = %.loc9_19.9 (constants.%.ff6)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.loc9_19.3: <witness> = lookup_impl_witness %T, @Copy [symbolic = %Copy.lookup_impl_witness.loc9_19.3 (constants.%Copy.lookup_impl_witness.37b)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %T, (%Copy.lookup_impl_witness.loc9_19.3) [symbolic = %Copy.facet (constants.%Copy.facet.b0f)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.d11)]
// CHECK:STDOUT:   %.loc9_19.10: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet [symbolic = %.loc9_19.10 (constants.%.f1c)]
// CHECK:STDOUT:   %impl.elem0.loc9_19.4: @M.Big.%.loc9_19.10 (%.f1c) = impl_witness_access %Copy.lookup_impl_witness.loc9_19.3, element0 [symbolic = %impl.elem0.loc9_19.4 (constants.%impl.elem0.989)]
// CHECK:STDOUT:   %specific_impl_fn.loc9_19.3: <specific function> = specific_impl_function %impl.elem0.loc9_19.4, @Copy.WithSelf.Op(%Copy.facet) [symbolic = %specific_impl_fn.loc9_19.3 (constants.%specific_impl_fn.8fe)]
// CHECK:STDOUT:   %require_complete.loc9_19.2: <witness> = require_complete_type %tuple.type [symbolic = %require_complete.loc9_19.2 (constants.%require_complete.b1a)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%_.param.loc9_19.1: @M.Big.%T (%T.d9f), %_.param.loc9_19.2: @M.Big.%T (%T.d9f)) -> out %return.param: @M.Big.%M.loc9_19.1 (%M.115) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %.loc9_19.1: ref %u2 = class_element_access %return.param, element0
// CHECK:STDOUT:     %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem0.loc9_19.1: %.14a = impl_witness_access constants.%ImplicitAs.impl_witness.0b3, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.a33]
// CHECK:STDOUT:     %bound_method.loc9_19.1: <bound method> = bound_method %int_1, %impl.elem0.loc9_19.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.d97]
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0.loc9_19.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121]
// CHECK:STDOUT:     %bound_method.loc9_19.2: <bound method> = bound_method %int_1, %specific_fn [concrete = constants.%bound_method.b18]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u2 = call %bound_method.loc9_19.2(%int_1) [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:     %.loc9_19.2: init %u2 = converted %int_1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:     %.loc9_19.3: init %u2 to %.loc9_19.1 = in_place_init %.loc9_19.2 [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:     %.loc9_19.4: ref @M.Big.%.loc9_19.9 (%.ff6) = class_element_access %return.param, element1
// CHECK:STDOUT:     %.loc9_19.5: ref @M.Big.%tuple.type (%tuple.type.39d) = class_element_access %.loc9_19.4, element1
// CHECK:STDOUT:     %Copy.lookup_impl_witness.loc9_19.1: <witness> = lookup_impl_witness constants.%T.d9f, @Copy [symbolic = %Copy.lookup_impl_witness.loc9_19.3 (constants.%Copy.lookup_impl_witness.37b)]
// CHECK:STDOUT:     %impl.elem0.loc9_19.2: @M.Big.%.loc9_19.10 (%.f1c) = impl_witness_access %Copy.lookup_impl_witness.loc9_19.1, element0 [symbolic = %impl.elem0.loc9_19.4 (constants.%impl.elem0.989)]
// CHECK:STDOUT:     %bound_method.loc9_19.3: <bound method> = bound_method %_.param.loc9_19.1, %impl.elem0.loc9_19.2
// CHECK:STDOUT:     %specific_impl_fn.loc9_19.1: <specific function> = specific_impl_function %impl.elem0.loc9_19.2, @Copy.WithSelf.Op(constants.%Copy.facet.b0f) [symbolic = %specific_impl_fn.loc9_19.3 (constants.%specific_impl_fn.8fe)]
// CHECK:STDOUT:     %bound_method.loc9_19.4: <bound method> = bound_method %_.param.loc9_19.1, %specific_impl_fn.loc9_19.1
// CHECK:STDOUT:     %tuple.elem0: ref @M.Big.%T (%T.d9f) = tuple_access %.loc9_19.5, element0
// CHECK:STDOUT:     %Copy.WithSelf.Op.call.loc9_19.1: init @M.Big.%T (%T.d9f) to %tuple.elem0 = call %bound_method.loc9_19.4(%_.param.loc9_19.1)
// CHECK:STDOUT:     %Copy.lookup_impl_witness.loc9_19.2: <witness> = lookup_impl_witness constants.%T.d9f, @Copy [symbolic = %Copy.lookup_impl_witness.loc9_19.3 (constants.%Copy.lookup_impl_witness.37b)]
// CHECK:STDOUT:     %impl.elem0.loc9_19.3: @M.Big.%.loc9_19.10 (%.f1c) = impl_witness_access %Copy.lookup_impl_witness.loc9_19.2, element0 [symbolic = %impl.elem0.loc9_19.4 (constants.%impl.elem0.989)]
// CHECK:STDOUT:     %bound_method.loc9_19.5: <bound method> = bound_method %_.param.loc9_19.2, %impl.elem0.loc9_19.3
// CHECK:STDOUT:     %specific_impl_fn.loc9_19.2: <specific function> = specific_impl_function %impl.elem0.loc9_19.3, @Copy.WithSelf.Op(constants.%Copy.facet.b0f) [symbolic = %specific_impl_fn.loc9_19.3 (constants.%specific_impl_fn.8fe)]
// CHECK:STDOUT:     %bound_method.loc9_19.6: <bound method> = bound_method %_.param.loc9_19.2, %specific_impl_fn.loc9_19.2
// CHECK:STDOUT:     %tuple.elem1: ref @M.Big.%T (%T.d9f) = tuple_access %.loc9_19.5, element1
// CHECK:STDOUT:     %Copy.WithSelf.Op.call.loc9_19.2: init @M.Big.%T (%T.d9f) to %tuple.elem1 = call %bound_method.loc9_19.6(%_.param.loc9_19.2)
// CHECK:STDOUT:     %.loc11_18.1: @M.Big.%tuple.type (%tuple.type.39d) = tuple_literal (%Copy.WithSelf.Op.call.loc9_19.1, %Copy.WithSelf.Op.call.loc9_19.2)
// CHECK:STDOUT:     %.loc11_18.2: init @M.Big.%T (%T.d9f) to %tuple.elem0 = in_place_init %Copy.WithSelf.Op.call.loc9_19.1
// CHECK:STDOUT:     %.loc11_18.3: init @M.Big.%T (%T.d9f) to %tuple.elem1 = in_place_init %Copy.WithSelf.Op.call.loc9_19.2
// CHECK:STDOUT:     %.loc11_18.4: init @M.Big.%tuple.type (%tuple.type.39d) to %.loc9_19.5 = tuple_init (%.loc11_18.2, %.loc11_18.3)
// CHECK:STDOUT:     %.loc9_19.6: init @M.Big.%tuple.type (%tuple.type.39d) = converted %.loc11_18.1, %.loc11_18.4
// CHECK:STDOUT:     %.loc9_19.7: init @M.Big.%M.loc9_19.1 (%M.115) to %return.param = class_init (%.loc9_19.3, %.loc9_19.6)
// CHECK:STDOUT:     return %.loc9_19.7 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F8(%m.param: %M.a33) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %m.ref: %M.a33 = name_ref m, %m
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.6b7 = expr_pattern %None.ref [concrete] in {
// CHECK:STDOUT:       %.loc17_10.2: %M.a33 = specific_constant @M.%None, @M(constants.%i8) [concrete = constants.%M.val.eca]
// CHECK:STDOUT:       %None.ref: %M.a33 = name_ref None, %.loc17_10.2 [concrete = constants.%M.val.eca]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc17_10.1: %M.a33 = splice_block %None.ref [concrete = constants.%M.val.eca] {
// CHECK:STDOUT:     %.loc17_10.2: %M.a33 = specific_constant @M.%None, @M(constants.%i8) [concrete = constants.%M.val.eca]
// CHECK:STDOUT:     %None.ref: %M.a33 = name_ref None, %.loc17_10.2 [concrete = constants.%M.val.eca]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %impl.elem0.loc17_16.1: %.14a = impl_witness_access constants.%ImplicitAs.impl_witness.0b3, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.a33]
// CHECK:STDOUT:   %bound_method.loc17_16.1: <bound method> = bound_method %int_2, %impl.elem0.loc17_16.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9ae]
// CHECK:STDOUT:   %specific_fn.loc17_16.1: <specific function> = specific_function %impl.elem0.loc17_16.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121]
// CHECK:STDOUT:   %bound_method.loc17_16.2: <bound method> = bound_method %int_2, %specific_fn.loc17_16.1 [concrete = constants.%bound_method.7e5]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc17_16: init %u2 = call %bound_method.loc17_16.2(%int_2) [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc17_16.1: %u2 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc17_16 [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc17_16.2: %u2 = converted %int_2, %.loc17_16.1 [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc17_16.3: ref %u2 = class_element_access %m.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc17_16.2: %.e0c = impl_witness_access constants.%EqWith.impl_witness.edc, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.3d0]
// CHECK:STDOUT:   %bound_method.loc17_16.3: <bound method> = bound_method %.loc17_16.2, %impl.elem0.loc17_16.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc17_16.2: <specific function> = specific_function %impl.elem0.loc17_16.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_2.ecc, constants.%int_2.ecc) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.5fc]
// CHECK:STDOUT:   %bound_method.loc17_16.4: <bound method> = bound_method %.loc17_16.2, %specific_fn.loc17_16.2 [concrete = constants.%bound_method.23f]
// CHECK:STDOUT:   %.loc17_16.4: %u2 = acquire_value %.loc17_16.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc17_16.4(%.loc17_16.2, %.loc17_16.4)
// CHECK:STDOUT:   %.loc17_16.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc17_16.6: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc17_16.5
// CHECK:STDOUT:   if %.loc17_16.6 br !match.case.then else br !match.case.else
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc17_29: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc17_29.1: <bound method> = bound_method %int_0, %impl.elem0.loc17_29 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc17_29: <specific function> = specific_function %impl.elem0.loc17_29, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc17_29.2: <bound method> = bound_method %int_0, %specific_fn.loc17_29 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc17_29: init %i32 = call %bound_method.loc17_29.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc17_29: init %i32 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc17_29 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc17_29
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else:
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc18: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc18_26.1: <bound method> = bound_method %int_1, %impl.elem0.loc18 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc18: <specific function> = specific_function %impl.elem0.loc18, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc18_26.2: <bound method> = bound_method %int_1, %specific_fn.loc18 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18: init %i32 = call %bound_method.loc18_26.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc18: init %i32 = converted %int_1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   return %.loc18
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_1.1(%self.param: ref %i8.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_1.2(%self.param: ref %i8) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F64(%m.param: %M.312) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %m.ref: %M.312 = name_ref m, %m
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.b71 = expr_pattern %None.ref [concrete] in {
// CHECK:STDOUT:       %.loc24_10.2: %M.312 = specific_constant @M.%None, @M(constants.%i64) [concrete = constants.%M.val.d8b]
// CHECK:STDOUT:       %None.ref: %M.312 = name_ref None, %.loc24_10.2 [concrete = constants.%M.val.d8b]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc24_10.1: %M.312 = splice_block %None.ref [concrete = constants.%M.val.d8b] {
// CHECK:STDOUT:     %.loc24_10.2: %M.312 = specific_constant @M.%None, @M(constants.%i64) [concrete = constants.%M.val.d8b]
// CHECK:STDOUT:     %None.ref: %M.312 = name_ref None, %.loc24_10.2 [concrete = constants.%M.val.d8b]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %impl.elem0.loc24_16.1: %.14a = impl_witness_access constants.%ImplicitAs.impl_witness.0b3, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.a33]
// CHECK:STDOUT:   %bound_method.loc24_16.1: <bound method> = bound_method %int_2, %impl.elem0.loc24_16.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9ae]
// CHECK:STDOUT:   %specific_fn.loc24_16.1: <specific function> = specific_function %impl.elem0.loc24_16.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121]
// CHECK:STDOUT:   %bound_method.loc24_16.2: <bound method> = bound_method %int_2, %specific_fn.loc24_16.1 [concrete = constants.%bound_method.7e5]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc24_16: init %u2 = call %bound_method.loc24_16.2(%int_2) [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc24_16.1: %u2 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc24_16 [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc24_16.2: %u2 = converted %int_2, %.loc24_16.1 [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc24_16.3: ref %u2 = class_element_access %m.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc24_16.2: %.e0c = impl_witness_access constants.%EqWith.impl_witness.edc, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.3d0]
// CHECK:STDOUT:   %bound_method.loc24_16.3: <bound method> = bound_method %.loc24_16.2, %impl.elem0.loc24_16.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc24_16.2: <specific function> = specific_function %impl.elem0.loc24_16.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_2.ecc, constants.%int_2.ecc) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.5fc]
// CHECK:STDOUT:   %bound_method.loc24_16.4: <bound method> = bound_method %.loc24_16.2, %specific_fn.loc24_16.2 [concrete = constants.%bound_method.23f]
// CHECK:STDOUT:   %.loc24_16.4: %u2 = acquire_value %.loc24_16.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc24_16.4(%.loc24_16.2, %.loc24_16.4)
// CHECK:STDOUT:   %.loc24_16.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc24_16.6: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc24_16.5
// CHECK:STDOUT:   if %.loc24_16.6 br !match.case.then else br !match.case.else
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc24_29: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc24_29.1: <bound method> = bound_method %int_0, %impl.elem0.loc24_29 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc24_29: <specific function> = specific_function %impl.elem0.loc24_29, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc24_29.2: <bound method> = bound_method %int_0, %specific_fn.loc24_29 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc24_29: init %i32 = call %bound_method.loc24_29.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc24_29: init %i32 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc24_29 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc24_29
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else:
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc25: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc25_26.1: <bound method> = bound_method %int_1, %impl.elem0.loc25 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc25: <specific function> = specific_function %impl.elem0.loc25, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc25_26.2: <bound method> = bound_method %int_1, %specific_fn.loc25 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc25: init %i32 = call %bound_method.loc25_26.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc25: init %i32 = converted %int_1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc25 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   return %.loc25
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_1.3(%self.param: ref %i64.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_1.4(%self.param: ref %i64) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %M.ref.loc30_18: %M.type = name_ref M, file.%M.decl [concrete = constants.%M.generic]
// CHECK:STDOUT:   %i8.loc30_20: type = type_literal constants.%i8 [concrete = constants.%i8]
// CHECK:STDOUT:   %M.loc30_22: type = class_type @M, @M(constants.%i8) [concrete = constants.%M.a33]
// CHECK:STDOUT:   %.loc30_23: %M.Small.type.e1b = specific_constant generated.%M.Small.decl, @M(constants.%i8) [concrete = constants.%M.Small.c33]
// CHECK:STDOUT:   %Small.ref: %M.Small.type.e1b = name_ref Small, %.loc30_23 [concrete = constants.%M.Small.c33]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %M.Small.specific_fn: <specific function> = specific_function %Small.ref, @M.Small(constants.%i8) [concrete = constants.%M.Small.specific_fn]
// CHECK:STDOUT:   %.loc30_31.1: ref %M.a33 = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc30: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc30_30.1: <bound method> = bound_method %int_1, %impl.elem0.loc30 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc30: <specific function> = specific_function %impl.elem0.loc30, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc30_30.2: <bound method> = bound_method %int_1, %specific_fn.loc30 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc30: init %i32 = call %bound_method.loc30_30.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc30_30.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc30 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc30_30.2: %i32 = converted %int_1, %.loc30_30.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %M.Small.call: init %M.a33 to %.loc30_31.1 = call %M.Small.specific_fn(%.loc30_30.2)
// CHECK:STDOUT:   %.loc30_31.2: ref %M.a33 = temporary %.loc30_31.1, %M.Small.call
// CHECK:STDOUT:   %.loc30_31.3: %M.a33 = acquire_value %.loc30_31.2
// CHECK:STDOUT:   %.loc30_14: type = splice_block %M.loc30_14 [concrete = constants.%M.a33] {
// CHECK:STDOUT:     %M.ref.loc30_10: %M.type = name_ref M, file.%M.decl [concrete = constants.%M.generic]
// CHECK:STDOUT:     %i8.loc30_12: type = type_literal constants.%i8 [concrete = constants.%i8]
// CHECK:STDOUT:     %M.loc30_14: type = class_type @M, @M(constants.%i8) [concrete = constants.%M.a33]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %s: %M.a33 = wrapper_binding s, %.loc30_31.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %s.patt: %pattern_type.6b7 = value_binding_pattern s [concrete = constants.%s.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %M.ref.loc31_19: %M.type = name_ref M, file.%M.decl [concrete = constants.%M.generic]
// CHECK:STDOUT:   %i64.loc31_21: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %M.loc31_24: type = class_type @M, @M(constants.%i64) [concrete = constants.%M.312]
// CHECK:STDOUT:   %.loc31_25: %M.Big.type.941 = specific_constant generated.%M.Big.decl, @M(constants.%i64) [concrete = constants.%M.Big.4bc]
// CHECK:STDOUT:   %Big.ref: %M.Big.type.941 = name_ref Big, %.loc31_25 [concrete = constants.%M.Big.4bc]
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %int_4: Core.IntLiteral = int_value 4 [concrete = constants.%int_4.0c1]
// CHECK:STDOUT:   %M.Big.specific_fn: <specific function> = specific_function %Big.ref, @M.Big(constants.%i64) [concrete = constants.%M.Big.specific_fn]
// CHECK:STDOUT:   %.loc31_34.1: ref %M.312 = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc31_30: %.b6d = impl_witness_access constants.%ImplicitAs.impl_witness.352, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.44e]
// CHECK:STDOUT:   %bound_method.loc31_30.1: <bound method> = bound_method %int_3, %impl.elem0.loc31_30 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.a72]
// CHECK:STDOUT:   %specific_fn.loc31_30: <specific function> = specific_function %impl.elem0.loc31_30, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87]
// CHECK:STDOUT:   %bound_method.loc31_30.2: <bound method> = bound_method %int_3, %specific_fn.loc31_30 [concrete = constants.%bound_method.2a1]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc31_30: init %i64 = call %bound_method.loc31_30.2(%int_3) [concrete = constants.%int_3.dc6]
// CHECK:STDOUT:   %.loc31_30.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc31_30 [concrete = constants.%int_3.dc6]
// CHECK:STDOUT:   %.loc31_30.2: %i64 = converted %int_3, %.loc31_30.1 [concrete = constants.%int_3.dc6]
// CHECK:STDOUT:   %impl.elem0.loc31_33: %.b6d = impl_witness_access constants.%ImplicitAs.impl_witness.352, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.44e]
// CHECK:STDOUT:   %bound_method.loc31_33.1: <bound method> = bound_method %int_4, %impl.elem0.loc31_33 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5f4]
// CHECK:STDOUT:   %specific_fn.loc31_33: <specific function> = specific_function %impl.elem0.loc31_33, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_64) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.c87]
// CHECK:STDOUT:   %bound_method.loc31_33.2: <bound method> = bound_method %int_4, %specific_fn.loc31_33 [concrete = constants.%bound_method.bb4]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc31_33: init %i64 = call %bound_method.loc31_33.2(%int_4) [concrete = constants.%int_4.ff1]
// CHECK:STDOUT:   %.loc31_33.1: %i64 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc31_33 [concrete = constants.%int_4.ff1]
// CHECK:STDOUT:   %.loc31_33.2: %i64 = converted %int_4, %.loc31_33.1 [concrete = constants.%int_4.ff1]
// CHECK:STDOUT:   %M.Big.call: init %M.312 to %.loc31_34.1 = call %M.Big.specific_fn(%.loc31_30.2, %.loc31_33.2)
// CHECK:STDOUT:   %.loc31_34.2: ref %M.312 = temporary %.loc31_34.1, %M.Big.call
// CHECK:STDOUT:   %.loc31_34.3: %M.312 = acquire_value %.loc31_34.2
// CHECK:STDOUT:   %.loc31_15: type = splice_block %M.loc31_15 [concrete = constants.%M.312] {
// CHECK:STDOUT:     %M.ref.loc31_10: %M.type = name_ref M, file.%M.decl [concrete = constants.%M.generic]
// CHECK:STDOUT:     %i64.loc31_12: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %M.loc31_15: type = class_type @M, @M(constants.%i64) [concrete = constants.%M.312]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %b: %M.312 = wrapper_binding b, %.loc31_34.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %b.patt: %pattern_type.b71 = value_binding_pattern b [concrete = constants.%b.patt.52d]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %F8.ref: %F8.type = name_ref F8, file.%F8.decl [concrete = constants.%F8]
// CHECK:STDOUT:   %s.ref: %M.a33 = name_ref s, %s
// CHECK:STDOUT:   %F8.call: init %i32 = call %F8.ref(%s.ref)
// CHECK:STDOUT:   %F64.ref: %F64.type = name_ref F64, file.%F64.decl [concrete = constants.%F64]
// CHECK:STDOUT:   %b.ref: %M.312 = name_ref b, %b
// CHECK:STDOUT:   %F64.call: init %i32 = call %F64.ref(%b.ref)
// CHECK:STDOUT:   %impl.elem1.loc32_16: %.1f1 = impl_witness_access constants.%AddWith.impl_witness.abf, element1 [concrete = constants.%Int.as.AddWith.impl.Op.e4c]
// CHECK:STDOUT:   %bound_method.loc32_16.1: <bound method> = bound_method %F8.call, %impl.elem1.loc32_16
// CHECK:STDOUT:   %specific_fn.loc32_16: <specific function> = specific_function %impl.elem1.loc32_16, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.453]
// CHECK:STDOUT:   %bound_method.loc32_16.2: <bound method> = bound_method %F8.call, %specific_fn.loc32_16
// CHECK:STDOUT:   %.loc32_14.1: %i32 = value_of_initializer %F8.call
// CHECK:STDOUT:   %.loc32_14.2: %i32 = converted %F8.call, %.loc32_14.1
// CHECK:STDOUT:   %.loc32_23.1: %i32 = value_of_initializer %F64.call
// CHECK:STDOUT:   %.loc32_23.2: %i32 = converted %F64.call, %.loc32_23.1
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc32_16.2(%.loc32_14.2, %.loc32_23.2)
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %impl.elem1.loc32_25: %.2e1 = impl_witness_access constants.%SubWith.impl_witness.ddd, element1 [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.2]
// CHECK:STDOUT:   %bound_method.loc32_25.1: <bound method> = bound_method %Int.as.AddWith.impl.Op.call, %impl.elem1.loc32_25
// CHECK:STDOUT:   %specific_fn.loc32_25: <specific function> = specific_function %impl.elem1.loc32_25, @Int.as.SubWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.specific_fn.ea7552.1]
// CHECK:STDOUT:   %bound_method.loc32_25.2: <bound method> = bound_method %Int.as.AddWith.impl.Op.call, %specific_fn.loc32_25
// CHECK:STDOUT:   %.loc32_16.1: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc32_16.2: %i32 = converted %Int.as.AddWith.impl.Op.call, %.loc32_16.1
// CHECK:STDOUT:   %.loc32_25: %Int.as.SubWith.impl.Op.type.1d0fca.1 = specific_constant imports.%Core.Op.21a, @Int.as.SubWith.impl.393(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.SubWith.impl.Op.type.1d0fca.1 = name_ref Op, %.loc32_25 [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.1]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.bound: <bound method> = bound_method %.loc32_16.2, %Op.ref
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.SubWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.specific_fn.ea7552.2]
// CHECK:STDOUT:   %bound_method.loc32_25.3: <bound method> = bound_method %.loc32_16.2, %Int.as.SubWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc32: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc32_27.1: <bound method> = bound_method %int_2, %impl.elem0.loc32 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.93f]
// CHECK:STDOUT:   %specific_fn.loc32_27: <specific function> = specific_function %impl.elem0.loc32, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc32_27.2: <bound method> = bound_method %int_2, %specific_fn.loc32_27 [concrete = constants.%bound_method.7df]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc32: init %i32 = call %bound_method.loc32_27.2(%int_2) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc32_27.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc32 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc32_27.2: %i32 = converted %int_2, %.loc32_27.1 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.call: init %i32 = call %bound_method.loc32_25.3(%.loc32_16.2, %.loc32_27.2)
// CHECK:STDOUT:   return %Int.as.SubWith.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31_34.1(%self.param: ref %u2.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31_34.2(%self.param: ref %u2) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31_34.3(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31_34.4(%self.param: ref %tuple.type.fc1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31_34.5(%self.param: ref %.7c1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31_34.6(%self.param: ref %struct_type.discriminant.payload.662) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc31_34.7(%self.param: ref %M.312) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc30_31.1(%self.param: ref %tuple.type.934) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc30_31.2(%self.param: ref %.8f3) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc30_31.3(%self.param: ref %struct_type.discriminant.payload.68f) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc30_31.4(%self.param: ref %M.a33) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @M(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc9_11.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc9_11.1 => constants.%T.d9f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @M.Small(constants.%T.d9f) {
// CHECK:STDOUT:   %T => constants.%T.d9f
// CHECK:STDOUT:   %M.loc9_19.1 => constants.%M.115
// CHECK:STDOUT:   %.loc9_19.9 => constants.%.e86
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.0a7
// CHECK:STDOUT:   %return.param_patt.loc9_19.2 => constants.%return.param_patt.d91
// CHECK:STDOUT:   %return.patt.loc9_19.2 => constants.%return.patt.bdb
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @M.Big(constants.%T.d9f) {
// CHECK:STDOUT:   %T => constants.%T.d9f
// CHECK:STDOUT:   %pattern_type.loc9_19.1 => constants.%pattern_type.e6836e.1
// CHECK:STDOUT:   %_.param_patt.loc9_19.3 => constants.%_.param_patt.79b
// CHECK:STDOUT:   %_.patt.loc9_19.3 => constants.%_.patt.2a8
// CHECK:STDOUT:   %M.loc9_19.1 => constants.%M.115
// CHECK:STDOUT:   %.loc9_19.8 => constants.%.e86
// CHECK:STDOUT:   %pattern_type.loc9_19.2 => constants.%pattern_type.0a7
// CHECK:STDOUT:   %return.param_patt.loc9_19.2 => constants.%return.param_patt.d91
// CHECK:STDOUT:   %return.patt.loc9_19.2 => constants.%return.patt.bdb
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @M(constants.%i8) {
// CHECK:STDOUT:   %T.patt.loc9_11.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc9_11.1 => constants.%i8
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.060
// CHECK:STDOUT:   %x.param_patt => constants.%x.param_patt.f3d
// CHECK:STDOUT:   %x.patt => constants.%x.patt.293
// CHECK:STDOUT:   %y.param_patt => constants.%y.param_patt.2c8
// CHECK:STDOUT:   %y.patt => constants.%y.patt.96e
// CHECK:STDOUT:   %require_complete.loc11 => constants.%complete_type.58c
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.934
// CHECK:STDOUT:   %.loc13_1.14 => constants.%.8f3
// CHECK:STDOUT:   %struct_type.discriminant.payload => constants.%struct_type.discriminant.payload.68f
// CHECK:STDOUT:   %complete_type.loc13_1.2 => constants.%complete_type.275
// CHECK:STDOUT:   %M.Small.type => constants.%M.Small.type.e1b
// CHECK:STDOUT:   %M.Small => constants.%M.Small.c33
// CHECK:STDOUT:   %M.Big.type => constants.%M.Big.type.82f
// CHECK:STDOUT:   %M.Big => constants.%M.Big.a84
// CHECK:STDOUT:   %M => constants.%M.a33
// CHECK:STDOUT:   %require_complete.loc13 => constants.%complete_type.275
// CHECK:STDOUT:   %uninit.loc13_1.2 => constants.%uninit.a54
// CHECK:STDOUT:   %M.val => constants.%M.val.eca
// CHECK:STDOUT:   %.loc13_1.15 => constants.%.b20
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @M(constants.%i64) {
// CHECK:STDOUT:   %T.patt.loc9_11.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc9_11.1 => constants.%i64
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.c0e
// CHECK:STDOUT:   %x.param_patt => constants.%x.param_patt.af9
// CHECK:STDOUT:   %x.patt => constants.%x.patt.3ca
// CHECK:STDOUT:   %y.param_patt => constants.%y.param_patt.000
// CHECK:STDOUT:   %y.patt => constants.%y.patt.c1e
// CHECK:STDOUT:   %require_complete.loc11 => constants.%complete_type.4a1
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.fc1
// CHECK:STDOUT:   %.loc13_1.14 => constants.%.7c1
// CHECK:STDOUT:   %struct_type.discriminant.payload => constants.%struct_type.discriminant.payload.662
// CHECK:STDOUT:   %complete_type.loc13_1.2 => constants.%complete_type.a93
// CHECK:STDOUT:   %M.Small.type => constants.%M.Small.type.f3d
// CHECK:STDOUT:   %M.Small => constants.%M.Small.c8a
// CHECK:STDOUT:   %M.Big.type => constants.%M.Big.type.941
// CHECK:STDOUT:   %M.Big => constants.%M.Big.4bc
// CHECK:STDOUT:   %M => constants.%M.312
// CHECK:STDOUT:   %require_complete.loc13 => constants.%complete_type.a93
// CHECK:STDOUT:   %uninit.loc13_1.2 => constants.%uninit.653
// CHECK:STDOUT:   %M.val => constants.%M.val.d8b
// CHECK:STDOUT:   %.loc13_1.15 => constants.%.4d1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @M.Small(constants.%i8) {
// CHECK:STDOUT:   %T => constants.%i8
// CHECK:STDOUT:   %M.loc9_19.1 => constants.%M.a33
// CHECK:STDOUT:   %.loc9_19.9 => constants.%.488
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.6b7
// CHECK:STDOUT:   %return.param_patt.loc9_19.2 => constants.%return.param_patt.475
// CHECK:STDOUT:   %return.patt.loc9_19.2 => constants.%return.patt.d8a
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.275
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.934
// CHECK:STDOUT:   %.loc9_19.10 => constants.%.8f3
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @M.Big(constants.%i64) {
// CHECK:STDOUT:   %T => constants.%i64
// CHECK:STDOUT:   %pattern_type.loc9_19.1 => constants.%pattern_type.c0e
// CHECK:STDOUT:   %_.param_patt.loc9_19.3 => constants.%_.param_patt.e18
// CHECK:STDOUT:   %_.patt.loc9_19.3 => constants.%_.patt.3a8
// CHECK:STDOUT:   %M.loc9_19.1 => constants.%M.312
// CHECK:STDOUT:   %.loc9_19.8 => constants.%.c6a
// CHECK:STDOUT:   %pattern_type.loc9_19.2 => constants.%pattern_type.b71
// CHECK:STDOUT:   %return.param_patt.loc9_19.2 => constants.%return.param_patt.627
// CHECK:STDOUT:   %return.patt.loc9_19.2 => constants.%return.patt.534
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc9_19.1 => constants.%complete_type.4a1
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.fc1
// CHECK:STDOUT:   %.loc9_19.9 => constants.%.7c1
// CHECK:STDOUT:   %Copy.lookup_impl_witness.loc9_19.3 => constants.%Copy.impl_witness.705
// CHECK:STDOUT:   %Copy.facet => constants.%Copy.facet.46e
// CHECK:STDOUT:   %Copy.WithSelf.Op.type => constants.%Copy.WithSelf.Op.type.751
// CHECK:STDOUT:   %.loc9_19.10 => constants.%.85d
// CHECK:STDOUT:   %impl.elem0.loc9_19.4 => constants.%Int.as.Copy.impl.Op.7f0
// CHECK:STDOUT:   %specific_impl_fn.loc9_19.3 => constants.%Int.as.Copy.impl.Op.specific_fn.a7e
// CHECK:STDOUT:   %require_complete.loc9_19.2 => constants.%complete_type.062
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- concrete_payload_in_generic.carbon = $concrete_payload_in_generic
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen.e58: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %P.type: type = parameterized_class_name_type @P [concrete]
// CHECK:STDOUT:   %P.generic: %P.type = struct_value () [concrete]
// CHECK:STDOUT:   %P.e16: type = class_type @P, @P(%T.d9f) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %u2: type = class_type @UInt, @UInt(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.434: type = custom_layout_type {size=4, align=4, .Tag@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.1e6: type = struct_type {.discriminant: %u2, .payload: %.434} [concrete]
// CHECK:STDOUT:   %complete_type.26c: <witness> = complete_type_witness %struct_type.discriminant.payload.1e6 [concrete]
// CHECK:STDOUT:   %struct_type.discriminant: type = struct_type {.discriminant: %u2} [concrete]
// CHECK:STDOUT:   %_.param_patt: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %_.patt: %pattern_type.d94 = wrapper_binding_pattern _, %_.param_patt [concrete]
// CHECK:STDOUT:   %.ed6: Core.Form = init_form %P.e16 [symbolic]
// CHECK:STDOUT:   %pattern_type.2d5: type = pattern_type %P.e16 [symbolic]
// CHECK:STDOUT:   %return.param_patt.73d: %pattern_type.2d5 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.809: %pattern_type.2d5 = return_slot_pattern %return.param_patt.73d, %P.e16 [symbolic]
// CHECK:STDOUT:   %P.Tag.type.88f: type = fn_type @P.Tag, @P(%T.d9f) [symbolic]
// CHECK:STDOUT:   %P.Tag.f14: %P.Tag.type.88f = struct_value () [symbolic]
// CHECK:STDOUT:   %u2.builtin: type = int_type unsigned, %int_2.ecc [concrete]
// CHECK:STDOUT:   %require_complete.27e: <witness> = require_complete_type %P.e16 [symbolic]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.173: type = facet_type <@ImplicitAs, @ImplicitAs(%u2)> [concrete]
// CHECK:STDOUT:   %To.586: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.0b3: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.7d7, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.573: %ImplicitAs.type.173 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.0b3) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.824: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u2, %ImplicitAs.facet.573) [concrete]
// CHECK:STDOUT:   %.14a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.824, %ImplicitAs.facet.573 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.548: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.a33: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.548 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.950: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.a33 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.a33, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %bound_method.afa: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121 [concrete]
// CHECK:STDOUT:   %int_0.fdb: %u2 = int_value 0 [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %P.Empty.type.913: type = fn_type @P.Empty, @P(%T.d9f) [symbolic]
// CHECK:STDOUT:   %P.Empty.d4b: %P.Empty.type.913 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.d97: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.a33 [concrete]
// CHECK:STDOUT:   %bound_method.b18: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121 [concrete]
// CHECK:STDOUT:   %int_1.cd4: %u2 = int_value 1 [concrete]
// CHECK:STDOUT:   %uninit: %.434 = uninitialized_value [concrete]
// CHECK:STDOUT:   %P.val.b85: %P.e16 = struct_value (%int_1.cd4, %uninit) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9ae: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.a33 [concrete]
// CHECK:STDOUT:   %bound_method.7e5: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121 [concrete]
// CHECK:STDOUT:   %int_2.830: %u2 = int_value 2 [concrete]
// CHECK:STDOUT:   %struct: %struct_type.discriminant = struct_value (%int_2.830) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.d31: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.97e: %UInt.as.Copy.impl.Op.type.d31 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.655: <witness> = impl_witness imports.%Copy.impl_witness_table.bb0, @UInt.as.Copy.impl(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %Copy.facet.452: %Copy.type = facet_value %u2, (%Copy.impl_witness.655) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.b47: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.452) [concrete]
// CHECK:STDOUT:   %.15f: type = fn_type_with_self_type %Copy.WithSelf.Op.type.b47, %Copy.facet.452 [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.406: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.8e1: %UInt.as.Copy.impl.Op.type.406 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.bound: <bound method> = bound_method %int_2.830, %UInt.as.Copy.impl.Op.8e1 [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %UInt.as.Copy.impl.Op.8e1, @UInt.as.Copy.impl.Op(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %bound_method.0e8: <bound method> = bound_method %int_2.830, %UInt.as.Copy.impl.Op.specific_fn [concrete]
// CHECK:STDOUT:   %P.val.344: %P.e16 = struct_value (%int_2.830, %uninit) [symbolic]
// CHECK:STDOUT:   %.55e: ref %P.e16 = temporary invalid, %P.val.344 [symbolic]
// CHECK:STDOUT:   %P.69a: type = class_type @P, @P(bool) [concrete]
// CHECK:STDOUT:   %pattern_type.a09: type = pattern_type %P.69a [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.a09 = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.a09 = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %P.Tag.type.449: type = fn_type @P.Tag, @P(bool) [concrete]
// CHECK:STDOUT:   %P.Tag.a74: %P.Tag.type.449 = struct_value () [concrete]
// CHECK:STDOUT:   %P.Empty.type.80e: type = fn_type @P.Empty, @P(bool) [concrete]
// CHECK:STDOUT:   %P.Empty.6cf: %P.Empty.type.80e = struct_value () [concrete]
// CHECK:STDOUT:   %P.val.dda: %P.69a = struct_value (%int_2.830, %uninit) [concrete]
// CHECK:STDOUT:   %.df03: ref %P.69a = temporary invalid, %P.val.dda [concrete]
// CHECK:STDOUT:   %EqWith.type.ca6: type = facet_type <@EqWith, @EqWith(%u2)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.002: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.65a: %UInt.as.EqWith.impl.Equal.type.002 = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.edc: <witness> = impl_witness imports.%EqWith.impl_witness_table.fe4, @UInt.as.EqWith.impl.b90(%int_2.ecc, %int_2.ecc) [concrete]
// CHECK:STDOUT:   %EqWith.facet.d50: %EqWith.type.ca6 = facet_value %u2, (%EqWith.impl_witness.edc) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.28b: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u2, %EqWith.facet.d50) [concrete]
// CHECK:STDOUT:   %.e0c: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.28b, %EqWith.facet.d50 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.663: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.b90(%int_2.ecc, %int_2.ecc) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.3d0: %UInt.as.EqWith.impl.Equal.type.663 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_2.830, %UInt.as.EqWith.impl.Equal.3d0 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.5fc: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.3d0, @UInt.as.EqWith.impl.Equal.1(%int_2.ecc, %int_2.ecc) [concrete]
// CHECK:STDOUT:   %bound_method.23f: <bound method> = bound_method %int_2.830, %UInt.as.EqWith.impl.Equal.specific_fn.5fc [concrete]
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
// CHECK:STDOUT:   %Run.type: type = fn_type @Run [concrete]
// CHECK:STDOUT:   %Run: %Run.type = struct_value () [concrete]
// CHECK:STDOUT:   %t.patt: %pattern_type.a09 = value_binding_pattern t [concrete]
// CHECK:STDOUT:   %int_7.29f: Core.IntLiteral = int_value 7 [concrete]
// CHECK:STDOUT:   %.8f5: Core.Form = init_form %P.69a [concrete]
// CHECK:STDOUT:   %return.param_patt.376: %pattern_type.a09 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.23c: %pattern_type.a09 = return_slot_pattern %return.param_patt.376, %P.69a [concrete]
// CHECK:STDOUT:   %P.Tag.specific_fn: <specific function> = specific_function %P.Tag.a74, @P.Tag(bool) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.981: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.4f6: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_7.a13: %i32 = int_value 7 [concrete]
// CHECK:STDOUT:   %e.patt: %pattern_type.a09 = value_binding_pattern e [concrete]
// CHECK:STDOUT:   %P.Empty.specific_fn: <specific function> = specific_function %P.Empty.6cf, @P.Empty(bool) [concrete]
// CHECK:STDOUT:   %AddWith.type.5d6: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.bd5: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.05a(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.339: %Int.as.AddWith.impl.Op.type.bd5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.7163d0.2: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.f670f2.1)> [symbolic]
// CHECK:STDOUT:   %U.51d: %ImplicitAs.type.7163d0.2 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.abf: <witness> = impl_witness imports.%AddWith.impl_witness_table.f9e, @Int.as.AddWith.impl.05a(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.facet.c42: %AddWith.type.5d6 = facet_value %i32, (%AddWith.impl_witness.abf) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.471: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.c42) [concrete]
// CHECK:STDOUT:   %.1f1: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.471, %AddWith.facet.c42 [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.85f: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.05a(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.e4c: %Int.as.AddWith.impl.Op.type.85f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.453: <specific function> = specific_function %Int.as.AddWith.impl.Op.e4c, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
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
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.93f: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.7df: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %P.val.653: %P.69a = struct_value (%int_1.cd4, %uninit) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.6b52: @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op.type (%UInt.as.Copy.impl.Op.type.d31) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op (constants.%UInt.as.Copy.impl.Op.97e)]
// CHECK:STDOUT:   %Copy.impl_witness_table.bb0 = impl_witness_table (%Core.import_ref.6b52), @UInt.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT:   %Core.import_ref.6f5a: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5a), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.770450.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.622: @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.bd5) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.05a.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.339)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.f9e = impl_witness_table (%Core.import_ref.770450.1, %Core.import_ref.622), @Int.as.AddWith.impl.05a [concrete]
// CHECK:STDOUT:   %Core.import_ref.770450.5 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.62c: @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.type.2 (%Int.as.SubWith.impl.Op.type.71af51.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.2 (constants.%Int.as.SubWith.impl.Op.e9451c.1)]
// CHECK:STDOUT:   %SubWith.impl_witness_table.cfe = impl_witness_table (%Core.import_ref.770450.5, %Core.import_ref.62c), @Int.as.SubWith.impl.393 [concrete]
// CHECK:STDOUT:   %Core.Op.21a: @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.type.1 (%Int.as.SubWith.impl.Op.type.71af51.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.1 (constants.%Int.as.SubWith.impl.Op.e9451c.2)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %P.Tag.decl: @P.%P.Tag.type (%P.Tag.type.88f) = fn_decl @P.Tag [symbolic = @P.%P.Tag (constants.%P.Tag.f14)] {
// CHECK:STDOUT:     %_.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%_.param_patt]
// CHECK:STDOUT:     %_.patt: %pattern_type.d94 = wrapper_binding_pattern _, %_.param_patt [concrete = constants.%_.patt]
// CHECK:STDOUT:     %return.param_patt.loc10_19.1: @P.Tag.%pattern_type (%pattern_type.2d5) = out_param_pattern [symbolic = %return.param_patt.loc10_19.2 (constants.%return.param_patt.73d)]
// CHECK:STDOUT:     %return.patt.loc10_19.1: @P.Tag.%pattern_type (%pattern_type.2d5) = return_slot_pattern %return.param_patt.loc10_19.1, %P.loc10_19.2 [symbolic = %return.patt.loc10_19.2 (constants.%return.patt.809)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %P.loc10_19.2: type = class_type @P, @P(constants.%T.d9f) [symbolic = %P.loc10_19.1 (constants.%P.e16)]
// CHECK:STDOUT:     %.loc10_19.10: Core.Form = init_form %P.loc10_19.2 [symbolic = %.loc10_19.9 (constants.%.ed6)]
// CHECK:STDOUT:     %_.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %_: %i32 = wrapper_binding _, %_.param
// CHECK:STDOUT:     %return.param: ref @P.Tag.%P.loc10_19.1 (%P.e16) = out_param call_param1
// CHECK:STDOUT:     %return: ref @P.Tag.%P.loc10_19.1 (%P.e16) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %P.Empty.decl: @P.%P.Empty.type (%P.Empty.type.913) = fn_decl @P.Empty [symbolic = @P.%P.Empty (constants.%P.Empty.d4b)] {
// CHECK:STDOUT:     %return.param_patt.loc10_19.1: @P.Empty.%pattern_type (%pattern_type.2d5) = out_param_pattern [symbolic = %return.param_patt.loc10_19.2 (constants.%return.param_patt.73d)]
// CHECK:STDOUT:     %return.patt.loc10_19.1: @P.Empty.%pattern_type (%pattern_type.2d5) = return_slot_pattern %return.param_patt.loc10_19.1, %P.loc10_19.2 [symbolic = %return.patt.loc10_19.2 (constants.%return.patt.809)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %P.loc10_19.2: type = class_type @P, @P(constants.%T.d9f) [symbolic = %P.loc10_19.1 (constants.%P.e16)]
// CHECK:STDOUT:     %.loc10_19.8: Core.Form = init_form %P.loc10_19.2 [symbolic = %.loc10_19.7 (constants.%.ed6)]
// CHECK:STDOUT:     %return.param: ref @P.Empty.%P.loc10_19.1 (%P.e16) = out_param call_param0
// CHECK:STDOUT:     %return: ref @P.Empty.%P.loc10_19.1 (%P.e16) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %P.decl: %P.type = class_decl @P [concrete = constants.%P.generic] {
// CHECK:STDOUT:     %T.patt.loc10_11.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc10_11.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc10_13.1: type = splice_block %.loc10_13.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %.loc10_13.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc10_11.2: type = symbolic_binding T, 0 [symbolic = %T.loc10_11.1 (constants.%T.d9f)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.a09 = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type.a09 = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc16_21: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %p.param: %P.69a = value_param call_param0
// CHECK:STDOUT:     %.loc16_15: type = splice_block %P [concrete = constants.%P.69a] {
// CHECK:STDOUT:       %P.ref: %P.type = name_ref P, file.%P.decl [concrete = constants.%P.generic]
// CHECK:STDOUT:       %.loc16_11: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:       %P: type = class_type @P, @P(bool) [concrete = constants.%P.69a]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %P.69a = wrapper_binding p, %p.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Run.decl: %Run.type = fn_decl @Run [concrete = constants.%Run] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc23: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic class @P(%T.loc10_11.2: type) {
// CHECK:STDOUT:   %T.patt.loc10_11.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc10_11.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc10_11.1: type = symbolic_binding T, 0 [symbolic = %T.loc10_11.1 (constants.%T.d9f)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %P.Tag.type: type = fn_type @P.Tag, @P(%T.loc10_11.1) [symbolic = %P.Tag.type (constants.%P.Tag.type.88f)]
// CHECK:STDOUT:   %P.Tag: @P.%P.Tag.type (%P.Tag.type.88f) = struct_value () [symbolic = %P.Tag (constants.%P.Tag.f14)]
// CHECK:STDOUT:   %P.Empty.type: type = fn_type @P.Empty, @P(%T.loc10_11.1) [symbolic = %P.Empty.type (constants.%P.Empty.type.913)]
// CHECK:STDOUT:   %P.Empty: @P.%P.Empty.type (%P.Empty.type.913) = struct_value () [symbolic = %P.Empty (constants.%P.Empty.d4b)]
// CHECK:STDOUT:   %P: type = class_type @P, @P(%T.loc10_11.1) [symbolic = %P (constants.%P.e16)]
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %P [symbolic = %require_complete (constants.%require_complete.27e)]
// CHECK:STDOUT:   %P.val: @P.%P (%P.e16) = struct_value (constants.%int_2.830, constants.%uninit) [symbolic = %P.val (constants.%P.val.344)]
// CHECK:STDOUT:   %.loc14_1.14: ref @P.%P (%P.e16) = temporary invalid, %P.val [symbolic = %.loc14_1.14 (constants.%.55e)]
// CHECK:STDOUT:
// CHECK:STDOUT:   class {
// CHECK:STDOUT:     %n.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %n: %i32 = wrapper_binding n, %n.param
// CHECK:STDOUT:     %.loc14_1.1: type = custom_layout_type {size=4, align=4, .Tag@0: %tuple.type.294} [concrete = constants.%.434]
// CHECK:STDOUT:     %complete_type: <witness> = complete_type_witness constants.%struct_type.discriminant.payload.1e6 [concrete = constants.%complete_type.26c]
// CHECK:STDOUT:     %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:     %impl.elem0.loc14_1.1: %.14a = impl_witness_access constants.%ImplicitAs.impl_witness.0b3, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.a33]
// CHECK:STDOUT:     %bound_method.loc14_1.1: <bound method> = bound_method %int_2, %impl.elem0.loc14_1.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9ae]
// CHECK:STDOUT:     %specific_fn.loc14_1.1: <specific function> = specific_function %impl.elem0.loc14_1.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121]
// CHECK:STDOUT:     %bound_method.loc14_1.2: <bound method> = bound_method %int_2, %specific_fn.loc14_1.1 [concrete = constants.%bound_method.7e5]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u2 = call %bound_method.loc14_1.2(%int_2) [concrete = constants.%int_2.830]
// CHECK:STDOUT:     %.loc14_1.2: %u2 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_2.830]
// CHECK:STDOUT:     %.loc14_1.3: %u2 = converted %int_2, %.loc14_1.2 [concrete = constants.%int_2.830]
// CHECK:STDOUT:     %.loc14_1.4: %struct_type.discriminant = struct_literal (%.loc14_1.3) [concrete = constants.%struct]
// CHECK:STDOUT:     %impl.elem0.loc14_1.2: %.15f = impl_witness_access constants.%Copy.impl_witness.655, element0 [concrete = constants.%UInt.as.Copy.impl.Op.8e1]
// CHECK:STDOUT:     %bound_method.loc14_1.3: <bound method> = bound_method %.loc14_1.3, %impl.elem0.loc14_1.2 [concrete = constants.%UInt.as.Copy.impl.Op.bound]
// CHECK:STDOUT:     %specific_fn.loc14_1.2: <specific function> = specific_function %impl.elem0.loc14_1.2, @UInt.as.Copy.impl.Op(constants.%int_2.ecc) [concrete = constants.%UInt.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc14_1.4: <bound method> = bound_method %.loc14_1.3, %specific_fn.loc14_1.2 [concrete = constants.%bound_method.0e8]
// CHECK:STDOUT:     %UInt.as.Copy.impl.Op.call: init %u2 = call %bound_method.loc14_1.4(%.loc14_1.3) [concrete = constants.%int_2.830]
// CHECK:STDOUT:     %.loc14_1.5: ref @P.%P (%P.e16) = temporary_storage
// CHECK:STDOUT:     %.loc14_1.6: ref %u2 = class_element_access %.loc14_1.5, element0
// CHECK:STDOUT:     %.loc14_1.7: init %u2 to %.loc14_1.6 = in_place_init %UInt.as.Copy.impl.Op.call [concrete = constants.%int_2.830]
// CHECK:STDOUT:     %.loc14_1.8: ref %.434 = class_element_access %.loc14_1.5, element1
// CHECK:STDOUT:     %uninit: %.434 = uninitialized_value [concrete = constants.%uninit]
// CHECK:STDOUT:     %.loc14_1.9: init %.434 to %.loc14_1.8 = in_place_init %uninit [concrete = constants.%uninit]
// CHECK:STDOUT:     %.loc14_1.10: init @P.%P (%P.e16) to %.loc14_1.5 = class_init (%.loc14_1.7, %.loc14_1.9) [symbolic = %P.val (constants.%P.val.344)]
// CHECK:STDOUT:     %.loc14_1.11: init @P.%P (%P.e16) = converted %.loc14_1.4, %.loc14_1.10 [symbolic = %P.val (constants.%P.val.344)]
// CHECK:STDOUT:     %.loc14_1.12: ref @P.%P (%P.e16) = temporary %.loc14_1.5, %.loc14_1.11 [symbolic = %.loc14_1.14 (constants.%.55e)]
// CHECK:STDOUT:     %.loc14_1.13: @P.%P (%P.e16) = acquire_value %.loc14_1.12 [symbolic = %P.val (constants.%P.val.344)]
// CHECK:STDOUT:     %None: @P.%P (%P.e16) = alias_binding None, %.loc14_1.13 [symbolic = %P.val (constants.%P.val.344)]
// CHECK:STDOUT:     complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     .Self = constants.%P.e16
// CHECK:STDOUT:     .Tag = generated.%P.Tag.decl
// CHECK:STDOUT:     .Empty = generated.%P.Empty.decl
// CHECK:STDOUT:     .None = %None
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_13.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_13.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @P.Tag(@P.%T.loc10_11.2: type) {
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0 [symbolic = %T (constants.%T.d9f)]
// CHECK:STDOUT:   %P.loc10_19.1: type = class_type @P, @P(%T) [symbolic = %P.loc10_19.1 (constants.%P.e16)]
// CHECK:STDOUT:   %.loc10_19.9: Core.Form = init_form %P.loc10_19.1 [symbolic = %.loc10_19.9 (constants.%.ed6)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %P.loc10_19.1 [symbolic = %pattern_type (constants.%pattern_type.2d5)]
// CHECK:STDOUT:   %return.param_patt.loc10_19.2: @P.Tag.%pattern_type (%pattern_type.2d5) = out_param_pattern [symbolic = %return.param_patt.loc10_19.2 (constants.%return.param_patt.73d)]
// CHECK:STDOUT:   %return.patt.loc10_19.2: @P.Tag.%pattern_type (%pattern_type.2d5) = return_slot_pattern %return.param_patt.loc10_19.2, %P.loc10_19.1 [symbolic = %return.patt.loc10_19.2 (constants.%return.patt.809)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %P.loc10_19.1 [symbolic = %require_complete (constants.%require_complete.27e)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%_.param: %i32) -> out %return.param: @P.Tag.%P.loc10_19.1 (%P.e16) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %.loc10_19.1: ref %u2 = class_element_access %return.param, element0
// CHECK:STDOUT:     %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:     %impl.elem0.loc10_19.1: %.14a = impl_witness_access constants.%ImplicitAs.impl_witness.0b3, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.a33]
// CHECK:STDOUT:     %bound_method.loc10_19.1: <bound method> = bound_method %int_0, %impl.elem0.loc10_19.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.950]
// CHECK:STDOUT:     %specific_fn.loc10_19.1: <specific function> = specific_function %impl.elem0.loc10_19.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121]
// CHECK:STDOUT:     %bound_method.loc10_19.2: <bound method> = bound_method %int_0, %specific_fn.loc10_19.1 [concrete = constants.%bound_method.afa]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u2 = call %bound_method.loc10_19.2(%int_0) [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:     %.loc10_19.2: init %u2 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:     %.loc10_19.3: init %u2 to %.loc10_19.1 = in_place_init %.loc10_19.2 [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:     %.loc10_19.4: ref %.434 = class_element_access %return.param, element1
// CHECK:STDOUT:     %.loc10_19.5: ref %tuple.type.294 = class_element_access %.loc10_19.4, element0
// CHECK:STDOUT:     %.loc11_14.1: %tuple.type.294 = tuple_literal (%_.param)
// CHECK:STDOUT:     %impl.elem0.loc10_19.2: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:     %bound_method.loc10_19.3: <bound method> = bound_method %_.param, %impl.elem0.loc10_19.2
// CHECK:STDOUT:     %specific_fn.loc10_19.2: <specific function> = specific_function %impl.elem0.loc10_19.2, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:     %bound_method.loc10_19.4: <bound method> = bound_method %_.param, %specific_fn.loc10_19.2
// CHECK:STDOUT:     %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc10_19.4(%_.param)
// CHECK:STDOUT:     %.loc11_14.2: init %tuple.type.294 to %.loc10_19.5 = tuple_init (%Int.as.Copy.impl.Op.call)
// CHECK:STDOUT:     %.loc10_19.6: init %tuple.type.294 = converted %.loc11_14.1, %.loc11_14.2
// CHECK:STDOUT:     %.loc10_19.7: init %tuple.type.294 to %.loc10_19.5 = in_place_init %.loc10_19.6
// CHECK:STDOUT:     %.loc10_19.8: init @P.Tag.%P.loc10_19.1 (%P.e16) to %return.param = class_init (%.loc10_19.3, %.loc10_19.7)
// CHECK:STDOUT:     return %.loc10_19.8 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @P.Empty(@P.%T.loc10_11.2: type) {
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0 [symbolic = %T (constants.%T.d9f)]
// CHECK:STDOUT:   %P.loc10_19.1: type = class_type @P, @P(%T) [symbolic = %P.loc10_19.1 (constants.%P.e16)]
// CHECK:STDOUT:   %.loc10_19.7: Core.Form = init_form %P.loc10_19.1 [symbolic = %.loc10_19.7 (constants.%.ed6)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %P.loc10_19.1 [symbolic = %pattern_type (constants.%pattern_type.2d5)]
// CHECK:STDOUT:   %return.param_patt.loc10_19.2: @P.Empty.%pattern_type (%pattern_type.2d5) = out_param_pattern [symbolic = %return.param_patt.loc10_19.2 (constants.%return.param_patt.73d)]
// CHECK:STDOUT:   %return.patt.loc10_19.2: @P.Empty.%pattern_type (%pattern_type.2d5) = return_slot_pattern %return.param_patt.loc10_19.2, %P.loc10_19.1 [symbolic = %return.patt.loc10_19.2 (constants.%return.patt.809)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %P.val: @P.Empty.%P.loc10_19.1 (%P.e16) = struct_value (constants.%int_1.cd4, constants.%uninit) [symbolic = %P.val (constants.%P.val.b85)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() -> out %return.param: @P.Empty.%P.loc10_19.1 (%P.e16) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %.loc10_19.1: ref %u2 = class_element_access %return.param, element0
// CHECK:STDOUT:     %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     %impl.elem0: %.14a = impl_witness_access constants.%ImplicitAs.impl_witness.0b3, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.a33]
// CHECK:STDOUT:     %bound_method.loc10_19.1: <bound method> = bound_method %int_1, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.d97]
// CHECK:STDOUT:     %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121]
// CHECK:STDOUT:     %bound_method.loc10_19.2: <bound method> = bound_method %int_1, %specific_fn [concrete = constants.%bound_method.b18]
// CHECK:STDOUT:     %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u2 = call %bound_method.loc10_19.2(%int_1) [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:     %.loc10_19.2: init %u2 = converted %int_1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:     %.loc10_19.3: init %u2 to %.loc10_19.1 = in_place_init %.loc10_19.2 [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:     %.loc10_19.4: ref %.434 = class_element_access %return.param, element1
// CHECK:STDOUT:     %uninit: %.434 = uninitialized_value [concrete = constants.%uninit]
// CHECK:STDOUT:     %.loc10_19.5: init %.434 to %.loc10_19.4 = in_place_init %uninit [concrete = constants.%uninit]
// CHECK:STDOUT:     %.loc10_19.6: init @P.Empty.%P.loc10_19.1 (%P.e16) to %return.param = class_init (%.loc10_19.3, %.loc10_19.5) [symbolic = %P.val (constants.%P.val.b85)]
// CHECK:STDOUT:     return %.loc10_19.6 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%p.param: %P.69a) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %P.69a = name_ref p, %p
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.a09 = expr_pattern %None.ref [concrete] in {
// CHECK:STDOUT:       %.loc18_10.2: %P.69a = specific_constant @P.%None, @P(bool) [concrete = constants.%P.val.dda]
// CHECK:STDOUT:       %None.ref: %P.69a = name_ref None, %.loc18_10.2 [concrete = constants.%P.val.dda]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc18_10.1: %P.69a = splice_block %None.ref [concrete = constants.%P.val.dda] {
// CHECK:STDOUT:     %.loc18_10.2: %P.69a = specific_constant @P.%None, @P(bool) [concrete = constants.%P.val.dda]
// CHECK:STDOUT:     %None.ref: %P.69a = name_ref None, %.loc18_10.2 [concrete = constants.%P.val.dda]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %impl.elem0.loc18_16.1: %.14a = impl_witness_access constants.%ImplicitAs.impl_witness.0b3, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.a33]
// CHECK:STDOUT:   %bound_method.loc18_16.1: <bound method> = bound_method %int_2, %impl.elem0.loc18_16.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9ae]
// CHECK:STDOUT:   %specific_fn.loc18_16.1: <specific function> = specific_function %impl.elem0.loc18_16.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.121]
// CHECK:STDOUT:   %bound_method.loc18_16.2: <bound method> = bound_method %int_2, %specific_fn.loc18_16.1 [concrete = constants.%bound_method.7e5]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18_16: init %u2 = call %bound_method.loc18_16.2(%int_2) [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc18_16.1: %u2 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18_16 [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc18_16.2: %u2 = converted %int_2, %.loc18_16.1 [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc18_16.3: ref %u2 = class_element_access %p.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc18_16.2: %.e0c = impl_witness_access constants.%EqWith.impl_witness.edc, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.3d0]
// CHECK:STDOUT:   %bound_method.loc18_16.3: <bound method> = bound_method %.loc18_16.2, %impl.elem0.loc18_16.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc18_16.2: <specific function> = specific_function %impl.elem0.loc18_16.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_2.ecc, constants.%int_2.ecc) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.5fc]
// CHECK:STDOUT:   %bound_method.loc18_16.4: <bound method> = bound_method %.loc18_16.2, %specific_fn.loc18_16.2 [concrete = constants.%bound_method.23f]
// CHECK:STDOUT:   %.loc18_16.4: %u2 = acquire_value %.loc18_16.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc18_16.4(%.loc18_16.2, %.loc18_16.4)
// CHECK:STDOUT:   %.loc18_16.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc18_16.6: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc18_16.5
// CHECK:STDOUT:   if %.loc18_16.6 br !match.case.then else br !match.case.else
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc18_29: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc18_29.1: <bound method> = bound_method %int_0, %impl.elem0.loc18_29 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.c5f]
// CHECK:STDOUT:   %specific_fn.loc18_29: <specific function> = specific_function %impl.elem0.loc18_29, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc18_29.2: <bound method> = bound_method %int_0, %specific_fn.loc18_29 [concrete = constants.%bound_method.98b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18_29: init %i32 = call %bound_method.loc18_29.2(%int_0) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc18_29: init %i32 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc18_29 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc18_29
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else:
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc19: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc19_26.1: <bound method> = bound_method %int_1, %impl.elem0.loc19 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc19: <specific function> = specific_function %impl.elem0.loc19, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc19_26.2: <bound method> = bound_method %int_1, %specific_fn.loc19 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19: init %i32 = call %bound_method.loc19_26.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc19: init %i32 = converted %int_1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   return %.loc19
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %P.ref.loc24_20: %P.type = name_ref P, file.%P.decl [concrete = constants.%P.generic]
// CHECK:STDOUT:   %.loc24_22: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:   %P.loc24_26: type = class_type @P, @P(bool) [concrete = constants.%P.69a]
// CHECK:STDOUT:   %.loc24_27: %P.Tag.type.449 = specific_constant generated.%P.Tag.decl, @P(bool) [concrete = constants.%P.Tag.a74]
// CHECK:STDOUT:   %Tag.ref: %P.Tag.type.449 = name_ref Tag, %.loc24_27 [concrete = constants.%P.Tag.a74]
// CHECK:STDOUT:   %int_7: Core.IntLiteral = int_value 7 [concrete = constants.%int_7.29f]
// CHECK:STDOUT:   %P.Tag.specific_fn: <specific function> = specific_function %Tag.ref, @P.Tag(bool) [concrete = constants.%P.Tag.specific_fn]
// CHECK:STDOUT:   %.loc24_33.1: ref %P.69a = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc24: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc24_32.1: <bound method> = bound_method %int_7, %impl.elem0.loc24 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.981]
// CHECK:STDOUT:   %specific_fn.loc24: <specific function> = specific_function %impl.elem0.loc24, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc24_32.2: <bound method> = bound_method %int_7, %specific_fn.loc24 [concrete = constants.%bound_method.4f6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc24: init %i32 = call %bound_method.loc24_32.2(%int_7) [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc24_32.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc24 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc24_32.2: %i32 = converted %int_7, %.loc24_32.1 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %P.Tag.call: init %P.69a to %.loc24_33.1 = call %P.Tag.specific_fn(%.loc24_32.2)
// CHECK:STDOUT:   %.loc24_33.2: ref %P.69a = temporary %.loc24_33.1, %P.Tag.call
// CHECK:STDOUT:   %.loc24_33.3: %P.69a = acquire_value %.loc24_33.2
// CHECK:STDOUT:   %.loc24_16: type = splice_block %P.loc24_16 [concrete = constants.%P.69a] {
// CHECK:STDOUT:     %P.ref.loc24_10: %P.type = name_ref P, file.%P.decl [concrete = constants.%P.generic]
// CHECK:STDOUT:     %.loc24_12: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %P.loc24_16: type = class_type @P, @P(bool) [concrete = constants.%P.69a]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %t: %P.69a = wrapper_binding t, %.loc24_33.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %t.patt: %pattern_type.a09 = value_binding_pattern t [concrete = constants.%t.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %P.ref.loc25_20: %P.type = name_ref P, file.%P.decl [concrete = constants.%P.generic]
// CHECK:STDOUT:   %.loc25_22: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:   %P.loc25_26: type = class_type @P, @P(bool) [concrete = constants.%P.69a]
// CHECK:STDOUT:   %.loc25_27: %P.Empty.type.80e = specific_constant generated.%P.Empty.decl, @P(bool) [concrete = constants.%P.Empty.6cf]
// CHECK:STDOUT:   %Empty.ref: %P.Empty.type.80e = name_ref Empty, %.loc25_27 [concrete = constants.%P.Empty.6cf]
// CHECK:STDOUT:   %P.Empty.specific_fn: <specific function> = specific_function %Empty.ref, @P.Empty(bool) [concrete = constants.%P.Empty.specific_fn]
// CHECK:STDOUT:   %.loc25_34.1: ref %P.69a = temporary_storage
// CHECK:STDOUT:   %P.Empty.call: init %P.69a to %.loc25_34.1 = call %P.Empty.specific_fn()
// CHECK:STDOUT:   %.loc25_34.2: ref %P.69a = temporary %.loc25_34.1, %P.Empty.call
// CHECK:STDOUT:   %.loc25_34.3: %P.69a = acquire_value %.loc25_34.2
// CHECK:STDOUT:   %.loc25_16: type = splice_block %P.loc25_16 [concrete = constants.%P.69a] {
// CHECK:STDOUT:     %P.ref.loc25_10: %P.type = name_ref P, file.%P.decl [concrete = constants.%P.generic]
// CHECK:STDOUT:     %.loc25_12: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %P.loc25_16: type = class_type @P, @P(bool) [concrete = constants.%P.69a]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %e: %P.69a = wrapper_binding e, %.loc25_34.3
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %e.patt: %pattern_type.a09 = value_binding_pattern e [concrete = constants.%e.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %F.ref.loc26_10: %F.type = name_ref F, file.%F.decl [concrete = constants.%F]
// CHECK:STDOUT:   %t.ref: %P.69a = name_ref t, %t
// CHECK:STDOUT:   %F.call.loc26_13: init %i32 = call %F.ref.loc26_10(%t.ref)
// CHECK:STDOUT:   %F.ref.loc26_17: %F.type = name_ref F, file.%F.decl [concrete = constants.%F]
// CHECK:STDOUT:   %e.ref: %P.69a = name_ref e, %e
// CHECK:STDOUT:   %F.call.loc26_20: init %i32 = call %F.ref.loc26_17(%e.ref)
// CHECK:STDOUT:   %impl.elem1.loc26_15: %.1f1 = impl_witness_access constants.%AddWith.impl_witness.abf, element1 [concrete = constants.%Int.as.AddWith.impl.Op.e4c]
// CHECK:STDOUT:   %bound_method.loc26_15.1: <bound method> = bound_method %F.call.loc26_13, %impl.elem1.loc26_15
// CHECK:STDOUT:   %specific_fn.loc26_15: <specific function> = specific_function %impl.elem1.loc26_15, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.453]
// CHECK:STDOUT:   %bound_method.loc26_15.2: <bound method> = bound_method %F.call.loc26_13, %specific_fn.loc26_15
// CHECK:STDOUT:   %.loc26_13.1: %i32 = value_of_initializer %F.call.loc26_13
// CHECK:STDOUT:   %.loc26_13.2: %i32 = converted %F.call.loc26_13, %.loc26_13.1
// CHECK:STDOUT:   %.loc26_20.1: %i32 = value_of_initializer %F.call.loc26_20
// CHECK:STDOUT:   %.loc26_20.2: %i32 = converted %F.call.loc26_20, %.loc26_20.1
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc26_15.2(%.loc26_13.2, %.loc26_20.2)
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %impl.elem1.loc26_22: %.2e1 = impl_witness_access constants.%SubWith.impl_witness.ddd, element1 [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.2]
// CHECK:STDOUT:   %bound_method.loc26_22.1: <bound method> = bound_method %Int.as.AddWith.impl.Op.call, %impl.elem1.loc26_22
// CHECK:STDOUT:   %specific_fn.loc26_22: <specific function> = specific_function %impl.elem1.loc26_22, @Int.as.SubWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.specific_fn.ea7552.1]
// CHECK:STDOUT:   %bound_method.loc26_22.2: <bound method> = bound_method %Int.as.AddWith.impl.Op.call, %specific_fn.loc26_22
// CHECK:STDOUT:   %.loc26_15.1: %i32 = value_of_initializer %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:   %.loc26_15.2: %i32 = converted %Int.as.AddWith.impl.Op.call, %.loc26_15.1
// CHECK:STDOUT:   %.loc26_22: %Int.as.SubWith.impl.Op.type.1d0fca.1 = specific_constant imports.%Core.Op.21a, @Int.as.SubWith.impl.393(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.SubWith.impl.Op.type.1d0fca.1 = name_ref Op, %.loc26_22 [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.1]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.bound: <bound method> = bound_method %.loc26_15.2, %Op.ref
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.SubWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.specific_fn.ea7552.2]
// CHECK:STDOUT:   %bound_method.loc26_22.3: <bound method> = bound_method %.loc26_15.2, %Int.as.SubWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc26: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc26_24.1: <bound method> = bound_method %int_2, %impl.elem0.loc26 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.93f]
// CHECK:STDOUT:   %specific_fn.loc26_24: <specific function> = specific_function %impl.elem0.loc26, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc26_24.2: <bound method> = bound_method %int_2, %specific_fn.loc26_24 [concrete = constants.%bound_method.7df]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc26: init %i32 = call %bound_method.loc26_24.2(%int_2) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc26_24.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc26 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc26_24.2: %i32 = converted %int_2, %.loc26_24.1 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.call: init %i32 = call %bound_method.loc26_22.3(%.loc26_15.2, %.loc26_24.2)
// CHECK:STDOUT:   return %Int.as.SubWith.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc25_34.1(%self.param: ref %u2.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc25_34.2(%self.param: ref %u2) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc25_34.3(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc25_34.4(%self.param: ref %.434) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc25_34.5(%self.param: ref %struct_type.discriminant.payload.1e6) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc25_34.6(%self.param: ref %P.69a) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @P(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc10_11.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc10_11.1 => constants.%T.d9f
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @P.Tag(constants.%T.d9f) {
// CHECK:STDOUT:   %T => constants.%T.d9f
// CHECK:STDOUT:   %P.loc10_19.1 => constants.%P.e16
// CHECK:STDOUT:   %.loc10_19.9 => constants.%.ed6
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.2d5
// CHECK:STDOUT:   %return.param_patt.loc10_19.2 => constants.%return.param_patt.73d
// CHECK:STDOUT:   %return.patt.loc10_19.2 => constants.%return.patt.809
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @P.Empty(constants.%T.d9f) {
// CHECK:STDOUT:   %T => constants.%T.d9f
// CHECK:STDOUT:   %P.loc10_19.1 => constants.%P.e16
// CHECK:STDOUT:   %.loc10_19.7 => constants.%.ed6
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.2d5
// CHECK:STDOUT:   %return.param_patt.loc10_19.2 => constants.%return.param_patt.73d
// CHECK:STDOUT:   %return.patt.loc10_19.2 => constants.%return.patt.809
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @P(bool) {
// CHECK:STDOUT:   %T.patt.loc10_11.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc10_11.1 => bool
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %P.Tag.type => constants.%P.Tag.type.449
// CHECK:STDOUT:   %P.Tag => constants.%P.Tag.a74
// CHECK:STDOUT:   %P.Empty.type => constants.%P.Empty.type.80e
// CHECK:STDOUT:   %P.Empty => constants.%P.Empty.6cf
// CHECK:STDOUT:   %P => constants.%P.69a
// CHECK:STDOUT:   %require_complete => constants.%complete_type.26c
// CHECK:STDOUT:   %P.val => constants.%P.val.dda
// CHECK:STDOUT:   %.loc14_1.14 => constants.%.df03
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @P.Tag(bool) {
// CHECK:STDOUT:   %T => bool
// CHECK:STDOUT:   %P.loc10_19.1 => constants.%P.69a
// CHECK:STDOUT:   %.loc10_19.9 => constants.%.8f5
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.a09
// CHECK:STDOUT:   %return.param_patt.loc10_19.2 => constants.%return.param_patt.376
// CHECK:STDOUT:   %return.patt.loc10_19.2 => constants.%return.patt.23c
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.26c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @P.Empty(bool) {
// CHECK:STDOUT:   %T => bool
// CHECK:STDOUT:   %P.loc10_19.1 => constants.%P.69a
// CHECK:STDOUT:   %.loc10_19.7 => constants.%.8f5
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.a09
// CHECK:STDOUT:   %return.param_patt.loc10_19.2 => constants.%return.param_patt.376
// CHECK:STDOUT:   %return.patt.loc10_19.2 => constants.%return.patt.23c
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %P.val => constants.%P.val.653
// CHECK:STDOUT: }
// CHECK:STDOUT:
