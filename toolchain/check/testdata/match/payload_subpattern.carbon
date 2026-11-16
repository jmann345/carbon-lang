// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/match/payload_subpattern.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/match/payload_subpattern.carbon

// Non-binding payload subpatterns in alternative patterns (W-008 W8a): the
// payload's expression subpatterns compare the payload's values in a block
// strictly dominated by the arm's discriminant test — the payload region of
// a non-active alternative is uninitialized storage — and the discriminant
// and payload conditions merge into the arm's single bool. A refutable
// payload arm records nothing toward exhaustiveness.

// --- literal.carbon
library "[[@TEST_NAME]]";

choice IntResult {
  Success(value: i32),
  Failure
}

//@dump-sem-ir-begin
fn F(r: IntResult) -> i32 {
  match (r) {
    case .Success(42) => { return 1; }
    default => { return 0; }
  }
  return -1;
}
//@dump-sem-ir-end

// --- mixed.carbon
library "[[@TEST_NAME]]";

choice Shape {
  Pair(a: i32, b: i32),
  Dot
}

//@dump-sem-ir-begin
fn F(s: Shape) -> i32 {
  match (s) {
    case .Pair(1, b: i32) => { return b; }
    default => { return 0; }
  }
  return -1;
}
//@dump-sem-ir-end

// --- multi_element.carbon
library "[[@TEST_NAME]]";

choice Shape {
  Pair(a: i32, b: i32),
  Dot
}

// Exhaustive without `default`: the refutable `.Pair(1, 2)` arm records
// nothing, and the all-binding `.Pair(a: i32, b: i32)` arm covers `.Pair`.
//@dump-sem-ir-begin
fn F(s: Shape) -> i32 {
  match (s) {
    case .Pair(1, 2) => { return 1; }
    case .Pair(a: i32, b: i32) => { return a + b; }
    case .Dot => { return 0; }
  }
  return -1;
}
//@dump-sem-ir-end

// --- guarded.carbon
library "[[@TEST_NAME]]";

choice IntResult {
  Success(value: i32),
  Failure
}

// The guard is checked after the bind pass, inline in the arm's body
// block, and a failed guard falls through to the next arm.
//@dump-sem-ir-begin
fn F(r: IntResult, b: bool) -> i32 {
  match (r) {
    case .Success(42) if (b) => { return 1; }
    case .Success(value: i32) => { return value; }
    default => { return 0; }
  }
  return -1;
}
//@dump-sem-ir-end

// --- single_alternative.carbon
library "[[@TEST_NAME]]";

choice Boxed {
  Only(x: i32)
}

// A single-alternative choice has no discriminant to test (W-068), so the
// payload conditions are the arm's whole condition; the all-binding arm
// keeps the match exhaustive without `default`.
//@dump-sem-ir-begin
fn F(v: Boxed) -> i32 {
  match (v) {
    case .Only(7) => { return 1; }
    case .Only(x: i32) => { return x; }
  }
  return -1;
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- literal.carbon = $literal
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %IntResult: type = class_type @IntResult [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.855: type = custom_layout_type {size=4, align=4, .Success@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %pattern_type.e14: type = pattern_type %IntResult [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d15: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.d15) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet.d15 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ff6: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %r.param_patt: %pattern_type.e14 = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt: %pattern_type.e14 = wrapper_binding_pattern r, %r.param_patt [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_42.20e: Core.IntLiteral = int_value 42 [concrete]
// CHECK:STDOUT:   %tuple.type.985: type = tuple_type (Core.IntLiteral) [concrete]
// CHECK:STDOUT:   %pattern_type.adb: type = pattern_type %tuple.type.985 [concrete]
// CHECK:STDOUT:   %.ed5: %pattern_type.adb = tuple_pattern (@F.%expr_patt) [concrete]
// CHECK:STDOUT:   %EqWith.type.ef7: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.11d: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.08c: %UInt.as.EqWith.impl.Equal.type.11d = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.975: <witness> = impl_witness imports.%EqWith.impl_witness_table.2b8, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.3a7: %EqWith.type.ef7 = facet_value %u1, (%EqWith.impl_witness.975) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.1b0: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.3a7) [concrete]
// CHECK:STDOUT:   %.cc4: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.1b0, %EqWith.facet.3a7 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.824: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.d82: %UInt.as.EqWith.impl.Equal.type.824 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.3ce: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.d82, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.cee: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete]
// CHECK:STDOUT:   %EqWith.type.2bc: type = facet_type <@EqWith, @EqWith(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.81c7d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %T.f16: %ImplicitAs.type.81c7d0.1 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.f29d5f.1: type = fn_type @T.as_type.as.EqWith.impl.Equal.3, @T.as_type.as.EqWith.impl.e67(%N, %T.f16) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.e8c54e.1: %T.as_type.as.EqWith.impl.Equal.type.f29d5f.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.f29d5f.2: type = fn_type @T.as_type.as.EqWith.impl.Equal.4, @T.as_type.as.EqWith.impl.e67(%N, %T.f16) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.e8c54e.2: %T.as_type.as.EqWith.impl.Equal.type.f29d5f.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.1bb: <witness> = impl_witness imports.%EqWith.impl_witness_table.44b, @T.as_type.as.EqWith.impl.e67(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %EqWith.facet.6ce: %EqWith.type.2bc = facet_value Core.IntLiteral, (%EqWith.impl_witness.1bb) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.a4d: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%i32, %EqWith.facet.6ce) [concrete]
// CHECK:STDOUT:   %.318: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.a4d, %EqWith.facet.6ce [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.386128.1: type = fn_type @T.as_type.as.EqWith.impl.Equal.4, @T.as_type.as.EqWith.impl.e67(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.567520.1: %T.as_type.as.EqWith.impl.Equal.type.386128.1 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.386128.2: type = fn_type @T.as_type.as.EqWith.impl.Equal.3, @T.as_type.as.EqWith.impl.e67(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.567520.2: %T.as_type.as.EqWith.impl.Equal.type.386128.2 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.696c5c.1: <bound method> = bound_method %int_42.20e, %T.as_type.as.EqWith.impl.Equal.567520.2 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.1: <specific function> = specific_function %T.as_type.as.EqWith.impl.Equal.567520.2, @T.as_type.as.EqWith.impl.Equal.3(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %bound_method.fae3aa.1: <bound method> = bound_method %int_42.20e, %T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.696c5c.2: <bound method> = bound_method %int_42.20e, %T.as_type.as.EqWith.impl.Equal.567520.1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.2: <specific function> = specific_function %T.as_type.as.EqWith.impl.Equal.567520.1, @T.as_type.as.EqWith.impl.Equal.4(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %bound_method.fae3aa.2: <bound method> = bound_method %int_42.20e, %T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.2 [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.81c: <bound method> = bound_method %int_42.20e, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.98e: <bound method> = bound_method %int_42.20e, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_42.db5: %i32 = int_value 42 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.3bd: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.036: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.import_ref.75e9: @T.as_type.as.EqWith.impl.e67.%T.as_type.as.EqWith.impl.Equal.type.2 (%T.as_type.as.EqWith.impl.Equal.type.f29d5f.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.EqWith.impl.e67.%T.as_type.as.EqWith.impl.Equal.2 (constants.%T.as_type.as.EqWith.impl.Equal.e8c54e.1)]
// CHECK:STDOUT:   %Core.import_ref.be3 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.44b = impl_witness_table (%Core.import_ref.75e9, %Core.import_ref.be3), @T.as_type.as.EqWith.impl.e67 [concrete]
// CHECK:STDOUT:   %Core.Equal.e4a: @T.as_type.as.EqWith.impl.e67.%T.as_type.as.EqWith.impl.Equal.type.1 (%T.as_type.as.EqWith.impl.Equal.type.f29d5f.2) = import_ref Core//prelude/types/int, Equal, loaded [symbolic = @T.as_type.as.EqWith.impl.e67.%T.as_type.as.EqWith.impl.Equal.1 (constants.%T.as_type.as.EqWith.impl.Equal.e8c54e.2)]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %r.param_patt: %pattern_type.e14 = value_param_pattern [concrete = constants.%r.param_patt]
// CHECK:STDOUT:     %r.patt: %pattern_type.e14 = wrapper_binding_pattern r, %r.param_patt [concrete = constants.%r.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc9: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %r.param: %IntResult = value_param call_param0
// CHECK:STDOUT:     %IntResult.ref: type = name_ref IntResult, file.%IntResult.decl [concrete = constants.%IntResult]
// CHECK:STDOUT:     %r: %IntResult = wrapper_binding r, %r.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%r.param: %IntResult) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %r.ref: %IntResult = name_ref r, %r
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.dc0 = expr_pattern %int_42 in [concrete] {
// CHECK:STDOUT:       %int_42: Core.IntLiteral = int_value 42 [concrete = constants.%int_42.20e]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc11_19.1: %pattern_type.adb = tuple_pattern (%expr_patt) [concrete = constants.%.ed5]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc11: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc11_23.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc11_23.1: <bound method> = bound_method %int_0.loc11, %impl.elem0.loc11_23.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837]
// CHECK:STDOUT:   %specific_fn.loc11_23.1: <specific function> = specific_function %impl.elem0.loc11_23.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc11_23.2: <bound method> = bound_method %int_0.loc11, %specific_fn.loc11_23.1 [concrete = constants.%bound_method.ff6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_23: init %u1 = call %bound_method.loc11_23.2(%int_0.loc11) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc11_23.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_23 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc11_23.2: %u1 = converted %int_0.loc11, %.loc11_23.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc11_23.3: ref %u1 = class_element_access %r.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc11_23.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc11_23.3: <bound method> = bound_method %.loc11_23.2, %impl.elem0.loc11_23.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc11_23.2: <specific function> = specific_function %impl.elem0.loc11_23.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc11_23.4: <bound method> = bound_method %.loc11_23.2, %specific_fn.loc11_23.2 [concrete = constants.%bound_method.cee]
// CHECK:STDOUT:   %.loc11_23.4: %u1 = acquire_value %.loc11_23.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc11_23.4(%.loc11_23.2, %.loc11_23.4)
// CHECK:STDOUT:   %.loc11_23.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc11_23.6: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc11_23.5
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   if %.loc11_23.6 br !match.case.then.loc11_23.1 else br !match.<unexpected BranchWithArg>(%false)
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc11_23.1:
// CHECK:STDOUT:   %.loc11_23.7: ref %.855 = class_element_access %r.ref, element1
// CHECK:STDOUT:   %.loc11_23.8: ref %tuple.type.294 = class_element_access %.loc11_23.7, element0
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %.loc11_23.8, element0
// CHECK:STDOUT:   %int_42: Core.IntLiteral = int_value 42 [concrete = constants.%int_42.20e]
// CHECK:STDOUT:   %impl.elem0.loc11_23.3: %.318 = impl_witness_access constants.%EqWith.impl_witness.1bb, element0 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.567520.2]
// CHECK:STDOUT:   %bound_method.loc11_23.5: <bound method> = bound_method %int_42, %impl.elem0.loc11_23.3 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.bound.696c5c.1]
// CHECK:STDOUT:   %specific_fn.loc11_23.3: <specific function> = specific_function %impl.elem0.loc11_23.3, @T.as_type.as.EqWith.impl.Equal.3(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.1]
// CHECK:STDOUT:   %bound_method.loc11_23.6: <bound method> = bound_method %int_42, %specific_fn.loc11_23.3 [concrete = constants.%bound_method.fae3aa.1]
// CHECK:STDOUT:   %.loc11_23.9: %i32 = acquire_value %tuple.elem0
// CHECK:STDOUT:   %.loc11_23.10: %T.as_type.as.EqWith.impl.Equal.type.386128.1 = specific_constant imports.%Core.Equal.e4a, @T.as_type.as.EqWith.impl.e67(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.567520.1]
// CHECK:STDOUT:   %Equal.ref: %T.as_type.as.EqWith.impl.Equal.type.386128.1 = name_ref Equal, %.loc11_23.10 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.567520.1]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_42, %Equal.ref [concrete = constants.%T.as_type.as.EqWith.impl.Equal.bound.696c5c.2]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %Equal.ref, @T.as_type.as.EqWith.impl.Equal.4(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.2]
// CHECK:STDOUT:   %bound_method.loc11_23.7: <bound method> = bound_method %int_42, %T.as_type.as.EqWith.impl.Equal.specific_fn [concrete = constants.%bound_method.fae3aa.2]
// CHECK:STDOUT:   %impl.elem0.loc11_19: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc11_19.1: <bound method> = bound_method %int_42, %impl.elem0.loc11_19 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.81c]
// CHECK:STDOUT:   %specific_fn.loc11_19: <specific function> = specific_function %impl.elem0.loc11_19, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc11_19.2: <bound method> = bound_method %int_42, %specific_fn.loc11_19 [concrete = constants.%bound_method.98e]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_19: init %i32 = call %bound_method.loc11_19.2(%int_42) [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %.loc11_19.2: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_19 [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %.loc11_19.3: %i32 = converted %int_42, %.loc11_19.2 [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc11_23.7(%.loc11_19.3, %.loc11_23.9)
// CHECK:STDOUT:   %.loc11_23.11: bool = value_of_initializer %T.as_type.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc11_23.12: bool = converted %T.as_type.as.EqWith.impl.Equal.call, %.loc11_23.11
// CHECK:STDOUT:   br !match.<unexpected BranchWithArg>(%.loc11_23.12)
// CHECK:STDOUT:
// CHECK:STDOUT: !match.<unexpected BranchWithArg>:
// CHECK:STDOUT:   %.loc11_23.13: bool = block_arg !match.<unexpected BranchWithArg>
// CHECK:STDOUT:   if %.loc11_23.13 br !match.case.then.loc11_23.2 else br !match.case.else
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc11_23.2:
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc11_36: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc11_36.1: <bound method> = bound_method %int_1, %impl.elem0.loc11_36 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282]
// CHECK:STDOUT:   %specific_fn.loc11_36: <specific function> = specific_function %impl.elem0.loc11_36, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc11_36.2: <bound method> = bound_method %int_1, %specific_fn.loc11_36 [concrete = constants.%bound_method.3bd]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_36: init %i32 = call %bound_method.loc11_36.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc11_36: init %i32 = converted %int_1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_36 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   return %.loc11_36
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else:
// CHECK:STDOUT:   %int_0.loc12: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc12: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc12_26.1: <bound method> = bound_method %int_0.loc12, %impl.elem0.loc12 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762]
// CHECK:STDOUT:   %specific_fn.loc12: <specific function> = specific_function %impl.elem0.loc12, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc12_26.2: <bound method> = bound_method %int_0.loc12, %specific_fn.loc12 [concrete = constants.%bound_method.036]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12: init %i32 = call %bound_method.loc12_26.2(%int_0.loc12) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc12: init %i32 = converted %int_0.loc12, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc12
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- mixed.carbon = $mixed
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Shape: type = class_type @Shape [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %tuple.type.35f: type = tuple_type (%i32, %i32) [concrete]
// CHECK:STDOUT:   %.df6: type = custom_layout_type {size=8, align=4, .Pair@0: %tuple.type.35f} [concrete]
// CHECK:STDOUT:   %pattern_type.6e5: type = pattern_type %Shape [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d15: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.d15) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet.d15 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ff6: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.95d: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.95d) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet.95d [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %s.param_patt: %pattern_type.6e5 = value_param_pattern [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.6e5 = wrapper_binding_pattern s, %s.param_patt [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %b.patt.094: %pattern_type.d94 = value_binding_pattern b [concrete]
// CHECK:STDOUT:   %tuple.type.b41: type = tuple_type (Core.IntLiteral, %i32) [concrete]
// CHECK:STDOUT:   %pattern_type.86b: type = pattern_type %tuple.type.b41 [concrete]
// CHECK:STDOUT:   %.abc: %pattern_type.86b = tuple_pattern (@F.%expr_patt, %b.patt.094) [concrete]
// CHECK:STDOUT:   %EqWith.type.ef7: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.11d: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.08c: %UInt.as.EqWith.impl.Equal.type.11d = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.975: <witness> = impl_witness imports.%EqWith.impl_witness_table.2b8, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.3a7: %EqWith.type.ef7 = facet_value %u1, (%EqWith.impl_witness.975) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.1b0: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.3a7) [concrete]
// CHECK:STDOUT:   %.cc4: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.1b0, %EqWith.facet.3a7 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.824: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.d82: %UInt.as.EqWith.impl.Equal.type.824 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.3ce: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.d82, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.cee: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete]
// CHECK:STDOUT:   %EqWith.type.2bc: type = facet_type <@EqWith, @EqWith(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.81c7d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %T.f16: %ImplicitAs.type.81c7d0.1 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.f29d5f.1: type = fn_type @T.as_type.as.EqWith.impl.Equal.3, @T.as_type.as.EqWith.impl.e67(%N, %T.f16) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.e8c54e.1: %T.as_type.as.EqWith.impl.Equal.type.f29d5f.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.f29d5f.2: type = fn_type @T.as_type.as.EqWith.impl.Equal.4, @T.as_type.as.EqWith.impl.e67(%N, %T.f16) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.e8c54e.2: %T.as_type.as.EqWith.impl.Equal.type.f29d5f.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.1bb: <witness> = impl_witness imports.%EqWith.impl_witness_table.44b, @T.as_type.as.EqWith.impl.e67(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %EqWith.facet.6ce: %EqWith.type.2bc = facet_value Core.IntLiteral, (%EqWith.impl_witness.1bb) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.a4d: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%i32, %EqWith.facet.6ce) [concrete]
// CHECK:STDOUT:   %.318: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.a4d, %EqWith.facet.6ce [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.386128.1: type = fn_type @T.as_type.as.EqWith.impl.Equal.4, @T.as_type.as.EqWith.impl.e67(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.567520.1: %T.as_type.as.EqWith.impl.Equal.type.386128.1 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.386128.2: type = fn_type @T.as_type.as.EqWith.impl.Equal.3, @T.as_type.as.EqWith.impl.e67(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.567520.2: %T.as_type.as.EqWith.impl.Equal.type.386128.2 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.78aa58.1: <bound method> = bound_method %int_1.5b8, %T.as_type.as.EqWith.impl.Equal.567520.2 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.1: <specific function> = specific_function %T.as_type.as.EqWith.impl.Equal.567520.2, @T.as_type.as.EqWith.impl.Equal.3(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %bound_method.c56f22.1: <bound method> = bound_method %int_1.5b8, %T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.78aa58.2: <bound method> = bound_method %int_1.5b8, %T.as_type.as.EqWith.impl.Equal.567520.1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.2: <specific function> = specific_function %T.as_type.as.EqWith.impl.Equal.567520.1, @T.as_type.as.EqWith.impl.Equal.4(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %bound_method.c56f22.2: <bound method> = bound_method %int_1.5b8, %T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.2 [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.3bd: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.036: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.import_ref.75e9: @T.as_type.as.EqWith.impl.e67.%T.as_type.as.EqWith.impl.Equal.type.2 (%T.as_type.as.EqWith.impl.Equal.type.f29d5f.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.EqWith.impl.e67.%T.as_type.as.EqWith.impl.Equal.2 (constants.%T.as_type.as.EqWith.impl.Equal.e8c54e.1)]
// CHECK:STDOUT:   %Core.import_ref.be3 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.44b = impl_witness_table (%Core.import_ref.75e9, %Core.import_ref.be3), @T.as_type.as.EqWith.impl.e67 [concrete]
// CHECK:STDOUT:   %Core.Equal.e4a: @T.as_type.as.EqWith.impl.e67.%T.as_type.as.EqWith.impl.Equal.type.1 (%T.as_type.as.EqWith.impl.Equal.type.f29d5f.2) = import_ref Core//prelude/types/int, Equal, loaded [symbolic = @T.as_type.as.EqWith.impl.e67.%T.as_type.as.EqWith.impl.Equal.1 (constants.%T.as_type.as.EqWith.impl.Equal.e8c54e.2)]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %s.param_patt: %pattern_type.6e5 = value_param_pattern [concrete = constants.%s.param_patt]
// CHECK:STDOUT:     %s.patt: %pattern_type.6e5 = wrapper_binding_pattern s, %s.param_patt [concrete = constants.%s.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc9 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc9: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc9: Core.Form = init_form %i32.loc9 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %s.param: %Shape = value_param call_param0
// CHECK:STDOUT:     %Shape.ref: type = name_ref Shape, file.%Shape.decl [concrete = constants.%Shape]
// CHECK:STDOUT:     %s: %Shape = wrapper_binding s, %s.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%s.param: %Shape) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %s.ref: %Shape = name_ref s, %s
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.dc0 = expr_pattern %int_1 in [concrete] {
// CHECK:STDOUT:       %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b.patt: %pattern_type.d94 = value_binding_pattern b [concrete = constants.%b.patt.094]
// CHECK:STDOUT:     %.loc11_25: %pattern_type.86b = tuple_pattern (%expr_patt, %b.patt) [concrete = constants.%.abc]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc11: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc11_27.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc11_27.1: <bound method> = bound_method %int_0.loc11, %impl.elem0.loc11_27.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837]
// CHECK:STDOUT:   %specific_fn.loc11_27.1: <specific function> = specific_function %impl.elem0.loc11_27.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc11_27.2: <bound method> = bound_method %int_0.loc11, %specific_fn.loc11_27.1 [concrete = constants.%bound_method.ff6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_27: init %u1 = call %bound_method.loc11_27.2(%int_0.loc11) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc11_27.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_27 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc11_27.2: %u1 = converted %int_0.loc11, %.loc11_27.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc11_27.3: ref %u1 = class_element_access %s.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc11_27.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc11_27.3: <bound method> = bound_method %.loc11_27.2, %impl.elem0.loc11_27.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc11_27.2: <specific function> = specific_function %impl.elem0.loc11_27.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc11_27.4: <bound method> = bound_method %.loc11_27.2, %specific_fn.loc11_27.2 [concrete = constants.%bound_method.cee]
// CHECK:STDOUT:   %.loc11_27.4: %u1 = acquire_value %.loc11_27.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc11_27.4(%.loc11_27.2, %.loc11_27.4)
// CHECK:STDOUT:   %.loc11_27.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc11_27.6: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc11_27.5
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   if %.loc11_27.6 br !match.case.then.loc11_27.1 else br !match.<unexpected BranchWithArg>(%false)
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc11_27.1:
// CHECK:STDOUT:   %.loc11_27.7: ref %.df6 = class_element_access %s.ref, element1
// CHECK:STDOUT:   %.loc11_27.8: ref %tuple.type.35f = class_element_access %.loc11_27.7, element0
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %.loc11_27.8, element0
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc11_27.3: %.318 = impl_witness_access constants.%EqWith.impl_witness.1bb, element0 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.567520.2]
// CHECK:STDOUT:   %bound_method.loc11_27.5: <bound method> = bound_method %int_1, %impl.elem0.loc11_27.3 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.bound.78aa58.1]
// CHECK:STDOUT:   %specific_fn.loc11_27.3: <specific function> = specific_function %impl.elem0.loc11_27.3, @T.as_type.as.EqWith.impl.Equal.3(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.1]
// CHECK:STDOUT:   %bound_method.loc11_27.6: <bound method> = bound_method %int_1, %specific_fn.loc11_27.3 [concrete = constants.%bound_method.c56f22.1]
// CHECK:STDOUT:   %.loc11_27.9: %i32 = acquire_value %tuple.elem0
// CHECK:STDOUT:   %.loc11_27.10: %T.as_type.as.EqWith.impl.Equal.type.386128.1 = specific_constant imports.%Core.Equal.e4a, @T.as_type.as.EqWith.impl.e67(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.567520.1]
// CHECK:STDOUT:   %Equal.ref: %T.as_type.as.EqWith.impl.Equal.type.386128.1 = name_ref Equal, %.loc11_27.10 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.567520.1]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_1, %Equal.ref [concrete = constants.%T.as_type.as.EqWith.impl.Equal.bound.78aa58.2]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %Equal.ref, @T.as_type.as.EqWith.impl.Equal.4(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.2]
// CHECK:STDOUT:   %bound_method.loc11_27.7: <bound method> = bound_method %int_1, %T.as_type.as.EqWith.impl.Equal.specific_fn [concrete = constants.%bound_method.c56f22.2]
// CHECK:STDOUT:   %impl.elem0.loc11_16: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc11_16.1: <bound method> = bound_method %int_1, %impl.elem0.loc11_16 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282]
// CHECK:STDOUT:   %specific_fn.loc11_16: <specific function> = specific_function %impl.elem0.loc11_16, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc11_16.2: <bound method> = bound_method %int_1, %specific_fn.loc11_16 [concrete = constants.%bound_method.3bd]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_16: init %i32 = call %bound_method.loc11_16.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc11_16.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc11_16 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc11_16.2: %i32 = converted %int_1, %.loc11_16.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc11_27.7(%.loc11_16.2, %.loc11_27.9)
// CHECK:STDOUT:   %.loc11_27.11: bool = value_of_initializer %T.as_type.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc11_27.12: bool = converted %T.as_type.as.EqWith.impl.Equal.call, %.loc11_27.11
// CHECK:STDOUT:   br !match.<unexpected BranchWithArg>(%.loc11_27.12)
// CHECK:STDOUT:
// CHECK:STDOUT: !match.<unexpected BranchWithArg>:
// CHECK:STDOUT:   %.loc11_27.13: bool = block_arg !match.<unexpected BranchWithArg>
// CHECK:STDOUT:   if %.loc11_27.13 br !match.case.then.loc11_27.2 else br !match.case.else
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc11_27.2:
// CHECK:STDOUT:   %.loc11_27.14: ref %.df6 = class_element_access %s.ref, element1
// CHECK:STDOUT:   %.loc11_27.15: ref %tuple.type.35f = class_element_access %.loc11_27.14, element0
// CHECK:STDOUT:   %tuple.elem1: ref %i32 = tuple_access %.loc11_27.15, element1
// CHECK:STDOUT:   %.loc11_27.16: %i32 = acquire_value %tuple.elem1
// CHECK:STDOUT:   %i32.loc11: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %b: %i32 = wrapper_binding b, %.loc11_27.16
// CHECK:STDOUT:   %b.ref: %i32 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0.loc11_39: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc11_39.1: <bound method> = bound_method %b.ref, %impl.elem0.loc11_39
// CHECK:STDOUT:   %specific_fn.loc11_39: <specific function> = specific_function %impl.elem0.loc11_39, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc11_39.2: <bound method> = bound_method %b.ref, %specific_fn.loc11_39
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc11_39.2(%b.ref)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else:
// CHECK:STDOUT:   %int_0.loc12: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc12: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc12_26.1: <bound method> = bound_method %int_0.loc12, %impl.elem0.loc12 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762]
// CHECK:STDOUT:   %specific_fn.loc12: <specific function> = specific_function %impl.elem0.loc12, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc12_26.2: <bound method> = bound_method %int_0.loc12, %specific_fn.loc12 [concrete = constants.%bound_method.036]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12: init %i32 = call %bound_method.loc12_26.2(%int_0.loc12) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc12: init %i32 = converted %int_0.loc12, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc12 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc12
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- multi_element.carbon = $multi_element
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Shape: type = class_type @Shape [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %tuple.type.35f: type = tuple_type (%i32, %i32) [concrete]
// CHECK:STDOUT:   %.df6: type = custom_layout_type {size=8, align=4, .Pair@0: %tuple.type.35f} [concrete]
// CHECK:STDOUT:   %pattern_type.6e5: type = pattern_type %Shape [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d15: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.d15) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet.d15 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ff6: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %bound_method.47f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %uninit: %.df6 = uninitialized_value [concrete]
// CHECK:STDOUT:   %Shape.val: %Shape = struct_value (%int_1.5c2, %uninit) [concrete]
// CHECK:STDOUT:   %s.param_patt: %pattern_type.6e5 = value_param_pattern [concrete]
// CHECK:STDOUT:   %s.patt: %pattern_type.6e5 = wrapper_binding_pattern s, %s.param_patt [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %tuple.type.f94: type = tuple_type (Core.IntLiteral, Core.IntLiteral) [concrete]
// CHECK:STDOUT:   %pattern_type.82e: type = pattern_type %tuple.type.f94 [concrete]
// CHECK:STDOUT:   %.0e9: %pattern_type.82e = tuple_pattern (@F.%expr_patt.loc13_16, @F.%expr_patt.loc13_19) [concrete]
// CHECK:STDOUT:   %EqWith.type.ef7: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.11d: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.08c: %UInt.as.EqWith.impl.Equal.type.11d = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.975: <witness> = impl_witness imports.%EqWith.impl_witness_table.2b8, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.3a7: %EqWith.type.ef7 = facet_value %u1, (%EqWith.impl_witness.975) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.1b0: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.3a7) [concrete]
// CHECK:STDOUT:   %.cc4: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.1b0, %EqWith.facet.3a7 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.824: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.d82: %UInt.as.EqWith.impl.Equal.type.824 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.916: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.3ce: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.d82, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.cee: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete]
// CHECK:STDOUT:   %EqWith.type.2bc: type = facet_type <@EqWith, @EqWith(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.81c7d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %T.f16: %ImplicitAs.type.81c7d0.1 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.f29d5f.1: type = fn_type @T.as_type.as.EqWith.impl.Equal.3, @T.as_type.as.EqWith.impl.e67(%N, %T.f16) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.e8c54e.1: %T.as_type.as.EqWith.impl.Equal.type.f29d5f.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.f29d5f.2: type = fn_type @T.as_type.as.EqWith.impl.Equal.4, @T.as_type.as.EqWith.impl.e67(%N, %T.f16) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.e8c54e.2: %T.as_type.as.EqWith.impl.Equal.type.f29d5f.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.1bb: <witness> = impl_witness imports.%EqWith.impl_witness_table.44b, @T.as_type.as.EqWith.impl.e67(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %EqWith.facet.6ce: %EqWith.type.2bc = facet_value Core.IntLiteral, (%EqWith.impl_witness.1bb) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.a4d: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%i32, %EqWith.facet.6ce) [concrete]
// CHECK:STDOUT:   %.318: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.a4d, %EqWith.facet.6ce [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.386128.1: type = fn_type @T.as_type.as.EqWith.impl.Equal.4, @T.as_type.as.EqWith.impl.e67(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.567520.1: %T.as_type.as.EqWith.impl.Equal.type.386128.1 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.386128.2: type = fn_type @T.as_type.as.EqWith.impl.Equal.3, @T.as_type.as.EqWith.impl.e67(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.567520.2: %T.as_type.as.EqWith.impl.Equal.type.386128.2 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.78aa58.1: <bound method> = bound_method %int_1.5b8, %T.as_type.as.EqWith.impl.Equal.567520.2 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.1: <specific function> = specific_function %T.as_type.as.EqWith.impl.Equal.567520.2, @T.as_type.as.EqWith.impl.Equal.3(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %bound_method.c56f22.1: <bound method> = bound_method %int_1.5b8, %T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.78aa58.2: <bound method> = bound_method %int_1.5b8, %T.as_type.as.EqWith.impl.Equal.567520.1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.2: <specific function> = specific_function %T.as_type.as.EqWith.impl.Equal.567520.1, @T.as_type.as.EqWith.impl.Equal.4(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %bound_method.c56f22.2: <bound method> = bound_method %int_1.5b8, %T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.2 [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.3bd: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.f9505a.1: <bound method> = bound_method %int_2.ecc, %T.as_type.as.EqWith.impl.Equal.567520.2 [concrete]
// CHECK:STDOUT:   %bound_method.b0c12f.1: <bound method> = bound_method %int_2.ecc, %T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.f9505a.2: <bound method> = bound_method %int_2.ecc, %T.as_type.as.EqWith.impl.Equal.567520.1 [concrete]
// CHECK:STDOUT:   %bound_method.b0c12f.2: <bound method> = bound_method %int_2.ecc, %T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.2 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8a6: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.a55: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %a.patt.413: %pattern_type.d94 = value_binding_pattern a [concrete]
// CHECK:STDOUT:   %b.patt.094: %pattern_type.d94 = value_binding_pattern b [concrete]
// CHECK:STDOUT:   %pattern_type.354: type = pattern_type %tuple.type.35f [concrete]
// CHECK:STDOUT:   %.c1d: %pattern_type.354 = tuple_pattern (%a.patt.413, %b.patt.094) [concrete]
// CHECK:STDOUT:   %AddWith.type.ff2: type = facet_type <@AddWith, @AddWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.543: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.d0c(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.9b8: %Int.as.AddWith.impl.Op.type.543 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.d3a: <witness> = impl_witness imports.%AddWith.impl_witness_table.174, @Int.as.AddWith.impl.d0c(%int_32) [concrete]
// CHECK:STDOUT:   %AddWith.facet.06d: %AddWith.type.ff2 = facet_value %i32, (%AddWith.impl_witness.d3a) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.590: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32, %AddWith.facet.06d) [concrete]
// CHECK:STDOUT:   %.abe: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.590, %AddWith.facet.06d [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.e40: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.d0c(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.f9e: %Int.as.AddWith.impl.Op.type.e40 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.3df: <specific function> = specific_function %Int.as.AddWith.impl.Op.f9e, @Int.as.AddWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.b10: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %bound_method.87c: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.036: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT:   %Negate.type: type = facet_type <@Negate> [concrete]
// CHECK:STDOUT:   %Negate.impl_witness: <witness> = impl_witness imports.%Negate.impl_witness_table [concrete]
// CHECK:STDOUT:   %Negate.facet: %Negate.type = facet_value Core.IntLiteral, (%Negate.impl_witness) [concrete]
// CHECK:STDOUT:   %Negate.WithSelf.Op.type.02e: type = fn_type @Negate.WithSelf.Op, @Negate.WithSelf(%Negate.facet) [concrete]
// CHECK:STDOUT:   %.2ac: type = fn_type_with_self_type %Negate.WithSelf.Op.type.02e, %Negate.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.type: type = fn_type @Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op: %Core.IntLiteral.as.Negate.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %int_-1.638: Core.IntLiteral = int_value -1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.6bf: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.b4c: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_-1.782: %i32 = int_value -1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.import_ref.75e9: @T.as_type.as.EqWith.impl.e67.%T.as_type.as.EqWith.impl.Equal.type.2 (%T.as_type.as.EqWith.impl.Equal.type.f29d5f.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.EqWith.impl.e67.%T.as_type.as.EqWith.impl.Equal.2 (constants.%T.as_type.as.EqWith.impl.Equal.e8c54e.1)]
// CHECK:STDOUT:   %Core.import_ref.be3 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.44b = impl_witness_table (%Core.import_ref.75e9, %Core.import_ref.be3), @T.as_type.as.EqWith.impl.e67 [concrete]
// CHECK:STDOUT:   %Core.Equal.e4a: @T.as_type.as.EqWith.impl.e67.%T.as_type.as.EqWith.impl.Equal.type.1 (%T.as_type.as.EqWith.impl.Equal.type.f29d5f.2) = import_ref Core//prelude/types/int, Equal, loaded [symbolic = @T.as_type.as.EqWith.impl.e67.%T.as_type.as.EqWith.impl.Equal.1 (constants.%T.as_type.as.EqWith.impl.Equal.e8c54e.2)]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.7d7: @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.543) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.9b8)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.174 = impl_witness_table (%Core.import_ref.dcfa65.1, %Core.import_ref.7d7), @Int.as.AddWith.impl.d0c [concrete]
// CHECK:STDOUT:   %Core.import_ref.abd9 = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9c34: %Core.IntLiteral.as.Negate.impl.Op.type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %Negate.impl_witness_table = impl_witness_table (%Core.import_ref.abd9, %Core.import_ref.9c34), @Core.IntLiteral.as.Negate.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %s.param_patt: %pattern_type.6e5 = value_param_pattern [concrete = constants.%s.param_patt]
// CHECK:STDOUT:     %s.patt: %pattern_type.6e5 = wrapper_binding_pattern s, %s.param_patt [concrete = constants.%s.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc11 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc11: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc11: Core.Form = init_form %i32.loc11 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %s.param: %Shape = value_param call_param0
// CHECK:STDOUT:     %Shape.ref: type = name_ref Shape, file.%Shape.decl [concrete = constants.%Shape]
// CHECK:STDOUT:     %s: %Shape = wrapper_binding s, %s.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%s.param: %Shape) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %s.ref: %Shape = name_ref s, %s
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt.loc13_16: %pattern_type.dc0 = expr_pattern %int_1.loc13_16 in [concrete] {
// CHECK:STDOUT:       %int_1.loc13_16: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %expr_patt.loc13_19: %pattern_type.dc0 = expr_pattern %int_2 in [concrete] {
// CHECK:STDOUT:       %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc13_20: %pattern_type.82e = tuple_pattern (%expr_patt.loc13_16, %expr_patt.loc13_19) [concrete = constants.%.0e9]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc13: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc13_22.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc13_22.1: <bound method> = bound_method %int_0.loc13, %impl.elem0.loc13_22.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837]
// CHECK:STDOUT:   %specific_fn.loc13_22.1: <specific function> = specific_function %impl.elem0.loc13_22.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc13_22.2: <bound method> = bound_method %int_0.loc13, %specific_fn.loc13_22.1 [concrete = constants.%bound_method.ff6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_22: init %u1 = call %bound_method.loc13_22.2(%int_0.loc13) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc13_22.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_22 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc13_22.2: %u1 = converted %int_0.loc13, %.loc13_22.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc13_22.3: ref %u1 = class_element_access %s.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc13_22.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc13_22.3: <bound method> = bound_method %.loc13_22.2, %impl.elem0.loc13_22.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.916]
// CHECK:STDOUT:   %specific_fn.loc13_22.2: <specific function> = specific_function %impl.elem0.loc13_22.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc13_22.4: <bound method> = bound_method %.loc13_22.2, %specific_fn.loc13_22.2 [concrete = constants.%bound_method.cee]
// CHECK:STDOUT:   %.loc13_22.4: %u1 = acquire_value %.loc13_22.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc13: init bool = call %bound_method.loc13_22.4(%.loc13_22.2, %.loc13_22.4)
// CHECK:STDOUT:   %.loc13_22.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc13
// CHECK:STDOUT:   %.loc13_22.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc13, %.loc13_22.5
// CHECK:STDOUT:   %false.loc13_22.1: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   if %.loc13_22.6 br !match.case.then.loc13_22.1 else br !match.<unexpected BranchWithArg>.loc13_22.1(%false.loc13_22.1)
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc13_22.1:
// CHECK:STDOUT:   %.loc13_22.7: ref %.df6 = class_element_access %s.ref, element1
// CHECK:STDOUT:   %.loc13_22.8: ref %tuple.type.35f = class_element_access %.loc13_22.7, element0
// CHECK:STDOUT:   %tuple.elem0.loc13: ref %i32 = tuple_access %.loc13_22.8, element0
// CHECK:STDOUT:   %tuple.elem1.loc13: ref %i32 = tuple_access %.loc13_22.8, element1
// CHECK:STDOUT:   %int_1.loc13_16: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc13_22.3: %.318 = impl_witness_access constants.%EqWith.impl_witness.1bb, element0 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.567520.2]
// CHECK:STDOUT:   %bound_method.loc13_22.5: <bound method> = bound_method %int_1.loc13_16, %impl.elem0.loc13_22.3 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.bound.78aa58.1]
// CHECK:STDOUT:   %specific_fn.loc13_22.3: <specific function> = specific_function %impl.elem0.loc13_22.3, @T.as_type.as.EqWith.impl.Equal.3(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.1]
// CHECK:STDOUT:   %bound_method.loc13_22.6: <bound method> = bound_method %int_1.loc13_16, %specific_fn.loc13_22.3 [concrete = constants.%bound_method.c56f22.1]
// CHECK:STDOUT:   %.loc13_22.9: %i32 = acquire_value %tuple.elem0.loc13
// CHECK:STDOUT:   %.loc13_22.10: %T.as_type.as.EqWith.impl.Equal.type.386128.1 = specific_constant imports.%Core.Equal.e4a, @T.as_type.as.EqWith.impl.e67(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.567520.1]
// CHECK:STDOUT:   %Equal.ref.loc13_22.1: %T.as_type.as.EqWith.impl.Equal.type.386128.1 = name_ref Equal, %.loc13_22.10 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.567520.1]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.loc13_22.1: <bound method> = bound_method %int_1.loc13_16, %Equal.ref.loc13_22.1 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.bound.78aa58.2]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn.loc13_22.1: <specific function> = specific_function %Equal.ref.loc13_22.1, @T.as_type.as.EqWith.impl.Equal.4(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.2]
// CHECK:STDOUT:   %bound_method.loc13_22.7: <bound method> = bound_method %int_1.loc13_16, %T.as_type.as.EqWith.impl.Equal.specific_fn.loc13_22.1 [concrete = constants.%bound_method.c56f22.2]
// CHECK:STDOUT:   %impl.elem0.loc13_16: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc13_16.1: <bound method> = bound_method %int_1.loc13_16, %impl.elem0.loc13_16 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282]
// CHECK:STDOUT:   %specific_fn.loc13_16: <specific function> = specific_function %impl.elem0.loc13_16, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc13_16.2: <bound method> = bound_method %int_1.loc13_16, %specific_fn.loc13_16 [concrete = constants.%bound_method.3bd]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_16: init %i32 = call %bound_method.loc13_16.2(%int_1.loc13_16) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc13_16.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_16 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc13_16.2: %i32 = converted %int_1.loc13_16, %.loc13_16.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.call.loc13_22.1: init bool = call %bound_method.loc13_22.7(%.loc13_16.2, %.loc13_22.9)
// CHECK:STDOUT:   %.loc13_22.11: bool = value_of_initializer %T.as_type.as.EqWith.impl.Equal.call.loc13_22.1
// CHECK:STDOUT:   %.loc13_22.12: bool = converted %T.as_type.as.EqWith.impl.Equal.call.loc13_22.1, %.loc13_22.11
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %impl.elem0.loc13_22.4: %.318 = impl_witness_access constants.%EqWith.impl_witness.1bb, element0 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.567520.2]
// CHECK:STDOUT:   %bound_method.loc13_22.8: <bound method> = bound_method %int_2, %impl.elem0.loc13_22.4 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.bound.f9505a.1]
// CHECK:STDOUT:   %specific_fn.loc13_22.4: <specific function> = specific_function %impl.elem0.loc13_22.4, @T.as_type.as.EqWith.impl.Equal.3(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.1]
// CHECK:STDOUT:   %bound_method.loc13_22.9: <bound method> = bound_method %int_2, %specific_fn.loc13_22.4 [concrete = constants.%bound_method.b0c12f.1]
// CHECK:STDOUT:   %.loc13_22.13: %i32 = acquire_value %tuple.elem1.loc13
// CHECK:STDOUT:   %.loc13_22.14: %T.as_type.as.EqWith.impl.Equal.type.386128.1 = specific_constant imports.%Core.Equal.e4a, @T.as_type.as.EqWith.impl.e67(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.567520.1]
// CHECK:STDOUT:   %Equal.ref.loc13_22.2: %T.as_type.as.EqWith.impl.Equal.type.386128.1 = name_ref Equal, %.loc13_22.14 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.567520.1]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.loc13_22.2: <bound method> = bound_method %int_2, %Equal.ref.loc13_22.2 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.bound.f9505a.2]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn.loc13_22.2: <specific function> = specific_function %Equal.ref.loc13_22.2, @T.as_type.as.EqWith.impl.Equal.4(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.2]
// CHECK:STDOUT:   %bound_method.loc13_22.10: <bound method> = bound_method %int_2, %T.as_type.as.EqWith.impl.Equal.specific_fn.loc13_22.2 [concrete = constants.%bound_method.b0c12f.2]
// CHECK:STDOUT:   %impl.elem0.loc13_19: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc13_19.1: <bound method> = bound_method %int_2, %impl.elem0.loc13_19 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8a6]
// CHECK:STDOUT:   %specific_fn.loc13_19: <specific function> = specific_function %impl.elem0.loc13_19, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc13_19.2: <bound method> = bound_method %int_2, %specific_fn.loc13_19 [concrete = constants.%bound_method.a55]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_19: init %i32 = call %bound_method.loc13_19.2(%int_2) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc13_19.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_19 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc13_19.2: %i32 = converted %int_2, %.loc13_19.1 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.call.loc13_22.2: init bool = call %bound_method.loc13_22.10(%.loc13_19.2, %.loc13_22.13)
// CHECK:STDOUT:   %.loc13_22.15: bool = value_of_initializer %T.as_type.as.EqWith.impl.Equal.call.loc13_22.2
// CHECK:STDOUT:   %.loc13_22.16: bool = converted %T.as_type.as.EqWith.impl.Equal.call.loc13_22.2, %.loc13_22.15
// CHECK:STDOUT:   %false.loc13_22.2: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   if %.loc13_22.12 br !match.case.then.loc13_22.2 else br !match.<unexpected BranchWithArg>.loc13_22.2(%false.loc13_22.2)
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc13_22.2:
// CHECK:STDOUT:   br !match.<unexpected BranchWithArg>.loc13_22.2(%.loc13_22.16)
// CHECK:STDOUT:
// CHECK:STDOUT: !match.<unexpected BranchWithArg>.loc13_22.2:
// CHECK:STDOUT:   %.loc13_22.17: bool = block_arg !match.<unexpected BranchWithArg>.loc13_22.2
// CHECK:STDOUT:   br !match.<unexpected BranchWithArg>.loc13_22.1(%.loc13_22.17)
// CHECK:STDOUT:
// CHECK:STDOUT: !match.<unexpected BranchWithArg>.loc13_22.1:
// CHECK:STDOUT:   %.loc13_22.18: bool = block_arg !match.<unexpected BranchWithArg>.loc13_22.1
// CHECK:STDOUT:   if %.loc13_22.18 br !match.case.then.loc13_22.3 else br !match.case.else.loc13
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc13_22.3:
// CHECK:STDOUT:   %int_1.loc13_34: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc13_35: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc13_35.1: <bound method> = bound_method %int_1.loc13_34, %impl.elem0.loc13_35 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282]
// CHECK:STDOUT:   %specific_fn.loc13_35: <specific function> = specific_function %impl.elem0.loc13_35, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc13_35.2: <bound method> = bound_method %int_1.loc13_34, %specific_fn.loc13_35 [concrete = constants.%bound_method.3bd]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_35: init %i32 = call %bound_method.loc13_35.2(%int_1.loc13_34) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc13_35: init %i32 = converted %int_1.loc13_34, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_35 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   return %.loc13_35
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc13:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %a.patt: %pattern_type.d94 = value_binding_pattern a [concrete = constants.%a.patt.413]
// CHECK:STDOUT:     %b.patt: %pattern_type.d94 = value_binding_pattern b [concrete = constants.%b.patt.094]
// CHECK:STDOUT:     %.loc14_30: %pattern_type.354 = tuple_pattern (%a.patt, %b.patt) [concrete = constants.%.c1d]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc14: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc14_32.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc14_32.1: <bound method> = bound_method %int_0.loc14, %impl.elem0.loc14_32.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837]
// CHECK:STDOUT:   %specific_fn.loc14_32.1: <specific function> = specific_function %impl.elem0.loc14_32.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc14_32.2: <bound method> = bound_method %int_0.loc14, %specific_fn.loc14_32.1 [concrete = constants.%bound_method.ff6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14: init %u1 = call %bound_method.loc14_32.2(%int_0.loc14) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc14_32.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc14_32.2: %u1 = converted %int_0.loc14, %.loc14_32.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc14_32.3: ref %u1 = class_element_access %s.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc14_32.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc14_32.3: <bound method> = bound_method %.loc14_32.2, %impl.elem0.loc14_32.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.916]
// CHECK:STDOUT:   %specific_fn.loc14_32.2: <specific function> = specific_function %impl.elem0.loc14_32.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc14_32.4: <bound method> = bound_method %.loc14_32.2, %specific_fn.loc14_32.2 [concrete = constants.%bound_method.cee]
// CHECK:STDOUT:   %.loc14_32.4: %u1 = acquire_value %.loc14_32.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc14: init bool = call %bound_method.loc14_32.4(%.loc14_32.2, %.loc14_32.4)
// CHECK:STDOUT:   %.loc14_32.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc14
// CHECK:STDOUT:   %.loc14_32.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc14, %.loc14_32.5
// CHECK:STDOUT:   if %.loc14_32.6 br !match.case.then.loc14 else br !match.case.else.loc14
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc14:
// CHECK:STDOUT:   %.loc14_32.7: ref %.df6 = class_element_access %s.ref, element1
// CHECK:STDOUT:   %.loc14_32.8: ref %tuple.type.35f = class_element_access %.loc14_32.7, element0
// CHECK:STDOUT:   %tuple.elem0.loc14: ref %i32 = tuple_access %.loc14_32.8, element0
// CHECK:STDOUT:   %tuple.elem1.loc14: ref %i32 = tuple_access %.loc14_32.8, element1
// CHECK:STDOUT:   %.loc14_32.9: %i32 = acquire_value %tuple.elem0.loc14
// CHECK:STDOUT:   %i32.loc14_19: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %a: %i32 = wrapper_binding a, %.loc14_32.9
// CHECK:STDOUT:   %.loc14_32.10: %i32 = acquire_value %tuple.elem1.loc14
// CHECK:STDOUT:   %i32.loc14_27: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %b: %i32 = wrapper_binding b, %.loc14_32.10
// CHECK:STDOUT:   %a.ref: %i32 = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %i32 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem1.loc14: %.abe = impl_witness_access constants.%AddWith.impl_witness.d3a, element1 [concrete = constants.%Int.as.AddWith.impl.Op.f9e]
// CHECK:STDOUT:   %bound_method.loc14_46.1: <bound method> = bound_method %a.ref, %impl.elem1.loc14
// CHECK:STDOUT:   %specific_fn.loc14_46: <specific function> = specific_function %impl.elem1.loc14, @Int.as.AddWith.impl.Op.1(constants.%int_32) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.3df]
// CHECK:STDOUT:   %bound_method.loc14_46.2: <bound method> = bound_method %a.ref, %specific_fn.loc14_46
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32 = call %bound_method.loc14_46.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc14:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt.loc15: %pattern_type.6e5 = expr_pattern %Dot.ref in [concrete] {
// CHECK:STDOUT:       %Dot.ref: %Shape = name_ref Dot, @Shape.%Dot [concrete = constants.%Shape.val]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Dot.ref: %Shape = name_ref Dot, @Shape.%Dot [concrete = constants.%Shape.val]
// CHECK:STDOUT:   %int_1.loc15: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc15_15.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc15_15.1: <bound method> = bound_method %int_1.loc15, %impl.elem0.loc15_15.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc15_15.1: <specific function> = specific_function %impl.elem0.loc15_15.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc15_15.2: <bound method> = bound_method %int_1.loc15, %specific_fn.loc15_15.1 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15_15: init %u1 = call %bound_method.loc15_15.2(%int_1.loc15) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc15_15.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15_15 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc15_15.2: %u1 = converted %int_1.loc15, %.loc15_15.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc15_15.3: ref %u1 = class_element_access %s.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc15_15.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc15_15.3: <bound method> = bound_method %.loc15_15.2, %impl.elem0.loc15_15.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.b10]
// CHECK:STDOUT:   %specific_fn.loc15_15.2: <specific function> = specific_function %impl.elem0.loc15_15.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc15_15.4: <bound method> = bound_method %.loc15_15.2, %specific_fn.loc15_15.2 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc15_15.4: %u1 = acquire_value %.loc15_15.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc15: init bool = call %bound_method.loc15_15.4(%.loc15_15.2, %.loc15_15.4)
// CHECK:STDOUT:   %.loc15_15.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc15
// CHECK:STDOUT:   %.loc15_15.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc15, %.loc15_15.5
// CHECK:STDOUT:   if %.loc15_15.6 br !match.case.then.loc15 else br !match.case.else.loc15
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc15:
// CHECK:STDOUT:   %int_0.loc15: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc15_28: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc15_28.1: <bound method> = bound_method %int_0.loc15, %impl.elem0.loc15_28 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762]
// CHECK:STDOUT:   %specific_fn.loc15_28: <specific function> = specific_function %impl.elem0.loc15_28, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc15_28.2: <bound method> = bound_method %int_0.loc15, %specific_fn.loc15_28 [concrete = constants.%bound_method.036]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15_28: init %i32 = call %bound_method.loc15_28.2(%int_0.loc15) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc15_28: init %i32 = converted %int_0.loc15, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15_28 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc15_28
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc15:
// CHECK:STDOUT:   br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT: !match.done:
// CHECK:STDOUT:   %int_1.loc17: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1.loc17: %.2ac = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %bound_method.loc17_10: <bound method> = bound_method %int_1.loc17, %impl.elem1.loc17 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.call: init Core.IntLiteral = call %bound_method.loc17_10(%int_1.loc17) [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %impl.elem0.loc17: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc17_12.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %impl.elem0.loc17 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.6bf]
// CHECK:STDOUT:   %specific_fn.loc17: <specific function> = specific_function %impl.elem0.loc17, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc17_12.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %specific_fn.loc17 [concrete = constants.%bound_method.b4c]
// CHECK:STDOUT:   %.loc17_10.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %.loc17_10.2: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call, %.loc17_10.1 [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc17: init %i32 = call %bound_method.loc17_12.2(%.loc17_10.2) [concrete = constants.%int_-1.782]
// CHECK:STDOUT:   %.loc17_12: init %i32 = converted %Core.IntLiteral.as.Negate.impl.Op.call, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc17 [concrete = constants.%int_-1.782]
// CHECK:STDOUT:   return %.loc17_12
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- guarded.carbon = $guarded
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %IntResult: type = class_type @IntResult [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.855: type = custom_layout_type {size=4, align=4, .Success@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %pattern_type.e14: type = pattern_type %IntResult [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.2a3: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.60e: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.51b: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.79a, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d15: %ImplicitAs.type.2a3 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.51b) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.cbf: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet.d15) [concrete]
// CHECK:STDOUT:   %.c58: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.cbf, %ImplicitAs.facet.d15 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.1, @Core.IntLiteral.as.ImplicitAs.impl.bd8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.470: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.fe1 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.470, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ff6: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.95d: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.95d) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet.95d [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %r.param_patt: %pattern_type.e14 = value_param_pattern [concrete]
// CHECK:STDOUT:   %r.patt: %pattern_type.e14 = wrapper_binding_pattern r, %r.param_patt [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %b.param_patt: %pattern_type.831 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.d80: %pattern_type.831 = wrapper_binding_pattern b, %b.param_patt [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_42.20e: Core.IntLiteral = int_value 42 [concrete]
// CHECK:STDOUT:   %tuple.type.985: type = tuple_type (Core.IntLiteral) [concrete]
// CHECK:STDOUT:   %pattern_type.adb: type = pattern_type %tuple.type.985 [concrete]
// CHECK:STDOUT:   %.ed5: %pattern_type.adb = tuple_pattern (@F.%expr_patt) [concrete]
// CHECK:STDOUT:   %EqWith.type.ef7: type = facet_type <@EqWith, @EqWith(%u1)> [concrete]
// CHECK:STDOUT:   %M: Core.IntLiteral = symbolic_binding M, 1 [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.11d: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%N, %M) [symbolic]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.08c: %UInt.as.EqWith.impl.Equal.type.11d = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.975: <witness> = impl_witness imports.%EqWith.impl_witness_table.2b8, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %EqWith.facet.3a7: %EqWith.type.ef7 = facet_value %u1, (%EqWith.impl_witness.975) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.1b0: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%u1, %EqWith.facet.3a7) [concrete]
// CHECK:STDOUT:   %.cc4: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.1b0, %EqWith.facet.3a7 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.type.824: type = fn_type @UInt.as.EqWith.impl.Equal.1, @UInt.as.EqWith.impl.4ed(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.d82: %UInt.as.EqWith.impl.Equal.type.824 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.3ce: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.d82, @UInt.as.EqWith.impl.Equal.1(%int_1.5b8, %int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.cee: <bound method> = bound_method %int_0.97a, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete]
// CHECK:STDOUT:   %EqWith.type.2bc: type = facet_type <@EqWith, @EqWith(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.81c7d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %T.f16: %ImplicitAs.type.81c7d0.1 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.f29d5f.1: type = fn_type @T.as_type.as.EqWith.impl.Equal.3, @T.as_type.as.EqWith.impl.e67(%N, %T.f16) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.e8c54e.1: %T.as_type.as.EqWith.impl.Equal.type.f29d5f.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.f29d5f.2: type = fn_type @T.as_type.as.EqWith.impl.Equal.4, @T.as_type.as.EqWith.impl.e67(%N, %T.f16) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.e8c54e.2: %T.as_type.as.EqWith.impl.Equal.type.f29d5f.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.1bb: <witness> = impl_witness imports.%EqWith.impl_witness_table.44b, @T.as_type.as.EqWith.impl.e67(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %EqWith.facet.6ce: %EqWith.type.2bc = facet_value Core.IntLiteral, (%EqWith.impl_witness.1bb) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.a4d: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%i32, %EqWith.facet.6ce) [concrete]
// CHECK:STDOUT:   %.318: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.a4d, %EqWith.facet.6ce [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.386128.1: type = fn_type @T.as_type.as.EqWith.impl.Equal.4, @T.as_type.as.EqWith.impl.e67(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.567520.1: %T.as_type.as.EqWith.impl.Equal.type.386128.1 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.386128.2: type = fn_type @T.as_type.as.EqWith.impl.Equal.3, @T.as_type.as.EqWith.impl.e67(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.567520.2: %T.as_type.as.EqWith.impl.Equal.type.386128.2 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.696c5c.1: <bound method> = bound_method %int_42.20e, %T.as_type.as.EqWith.impl.Equal.567520.2 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.1: <specific function> = specific_function %T.as_type.as.EqWith.impl.Equal.567520.2, @T.as_type.as.EqWith.impl.Equal.3(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %bound_method.fae3aa.1: <bound method> = bound_method %int_42.20e, %T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.696c5c.2: <bound method> = bound_method %int_42.20e, %T.as_type.as.EqWith.impl.Equal.567520.1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.2: <specific function> = specific_function %T.as_type.as.EqWith.impl.Equal.567520.1, @T.as_type.as.EqWith.impl.Equal.4(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %bound_method.fae3aa.2: <bound method> = bound_method %int_42.20e, %T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.2 [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.81c: <bound method> = bound_method %int_42.20e, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.98e: <bound method> = bound_method %int_42.20e, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_42.db5: %i32 = int_value 42 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.3bd: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %value.patt.1b5: %pattern_type.d94 = value_binding_pattern value [concrete]
// CHECK:STDOUT:   %pattern_type.6e0: type = pattern_type %tuple.type.294 [concrete]
// CHECK:STDOUT:   %.11c: %pattern_type.6e0 = tuple_pattern (%value.patt.1b5) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.036: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_0.753: %i32 = int_value 0 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.685: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.import_ref.75e9: @T.as_type.as.EqWith.impl.e67.%T.as_type.as.EqWith.impl.Equal.type.2 (%T.as_type.as.EqWith.impl.Equal.type.f29d5f.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.EqWith.impl.e67.%T.as_type.as.EqWith.impl.Equal.2 (constants.%T.as_type.as.EqWith.impl.Equal.e8c54e.1)]
// CHECK:STDOUT:   %Core.import_ref.be3 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.44b = impl_witness_table (%Core.import_ref.75e9, %Core.import_ref.be3), @T.as_type.as.EqWith.impl.e67 [concrete]
// CHECK:STDOUT:   %Core.Equal.e4a: @T.as_type.as.EqWith.impl.e67.%T.as_type.as.EqWith.impl.Equal.type.1 (%T.as_type.as.EqWith.impl.Equal.type.f29d5f.2) = import_ref Core//prelude/types/int, Equal, loaded [symbolic = @T.as_type.as.EqWith.impl.e67.%T.as_type.as.EqWith.impl.Equal.1 (constants.%T.as_type.as.EqWith.impl.Equal.e8c54e.2)]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %r.param_patt: %pattern_type.e14 = value_param_pattern [concrete = constants.%r.param_patt]
// CHECK:STDOUT:     %r.patt: %pattern_type.e14 = wrapper_binding_pattern r, %r.param_patt [concrete = constants.%r.patt]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.831 = value_param_pattern [concrete = constants.%b.param_patt]
// CHECK:STDOUT:     %b.patt: %pattern_type.831 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.d80]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc11 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc11: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc11_32: Core.Form = init_form %i32.loc11 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %r.param: %IntResult = value_param call_param0
// CHECK:STDOUT:     %IntResult.ref: type = name_ref IntResult, file.%IntResult.decl [concrete = constants.%IntResult]
// CHECK:STDOUT:     %r: %IntResult = wrapper_binding r, %r.param
// CHECK:STDOUT:     %b.param: bool = value_param call_param1
// CHECK:STDOUT:     %.loc11_23: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %b: bool = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param2
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%r.param: %IntResult, %b.param: bool) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %r.ref: %IntResult = name_ref r, %r
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.dc0 = expr_pattern %int_42 in [concrete] {
// CHECK:STDOUT:       %int_42: Core.IntLiteral = int_value 42 [concrete = constants.%int_42.20e]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc13_19.1: %pattern_type.adb = tuple_pattern (%expr_patt) [concrete = constants.%.ed5]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc13: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc13_23.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc13_23.1: <bound method> = bound_method %int_0.loc13, %impl.elem0.loc13_23.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837]
// CHECK:STDOUT:   %specific_fn.loc13_23.1: <specific function> = specific_function %impl.elem0.loc13_23.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc13_23.2: <bound method> = bound_method %int_0.loc13, %specific_fn.loc13_23.1 [concrete = constants.%bound_method.ff6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_23: init %u1 = call %bound_method.loc13_23.2(%int_0.loc13) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc13_23.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_23 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc13_23.2: %u1 = converted %int_0.loc13, %.loc13_23.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc13_23.3: ref %u1 = class_element_access %r.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc13_23.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc13_23.3: <bound method> = bound_method %.loc13_23.2, %impl.elem0.loc13_23.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc13_23.2: <specific function> = specific_function %impl.elem0.loc13_23.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc13_23.4: <bound method> = bound_method %.loc13_23.2, %specific_fn.loc13_23.2 [concrete = constants.%bound_method.cee]
// CHECK:STDOUT:   %.loc13_23.4: %u1 = acquire_value %.loc13_23.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc13: init bool = call %bound_method.loc13_23.4(%.loc13_23.2, %.loc13_23.4)
// CHECK:STDOUT:   %.loc13_23.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc13
// CHECK:STDOUT:   %.loc13_23.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc13, %.loc13_23.5
// CHECK:STDOUT:   %false: bool = bool_literal false [concrete = constants.%false]
// CHECK:STDOUT:   if %.loc13_23.6 br !.loc13_23.1 else br !.loc13_23.2(%false)
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc13_23.1:
// CHECK:STDOUT:   %.loc13_23.7: ref %.855 = class_element_access %r.ref, element1
// CHECK:STDOUT:   %.loc13_23.8: ref %tuple.type.294 = class_element_access %.loc13_23.7, element0
// CHECK:STDOUT:   %tuple.elem0.loc13: ref %i32 = tuple_access %.loc13_23.8, element0
// CHECK:STDOUT:   %int_42: Core.IntLiteral = int_value 42 [concrete = constants.%int_42.20e]
// CHECK:STDOUT:   %impl.elem0.loc13_23.3: %.318 = impl_witness_access constants.%EqWith.impl_witness.1bb, element0 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.567520.2]
// CHECK:STDOUT:   %bound_method.loc13_23.5: <bound method> = bound_method %int_42, %impl.elem0.loc13_23.3 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.bound.696c5c.1]
// CHECK:STDOUT:   %specific_fn.loc13_23.3: <specific function> = specific_function %impl.elem0.loc13_23.3, @T.as_type.as.EqWith.impl.Equal.3(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.1]
// CHECK:STDOUT:   %bound_method.loc13_23.6: <bound method> = bound_method %int_42, %specific_fn.loc13_23.3 [concrete = constants.%bound_method.fae3aa.1]
// CHECK:STDOUT:   %.loc13_23.9: %i32 = acquire_value %tuple.elem0.loc13
// CHECK:STDOUT:   %.loc13_23.10: %T.as_type.as.EqWith.impl.Equal.type.386128.1 = specific_constant imports.%Core.Equal.e4a, @T.as_type.as.EqWith.impl.e67(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.567520.1]
// CHECK:STDOUT:   %Equal.ref: %T.as_type.as.EqWith.impl.Equal.type.386128.1 = name_ref Equal, %.loc13_23.10 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.567520.1]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_42, %Equal.ref [concrete = constants.%T.as_type.as.EqWith.impl.Equal.bound.696c5c.2]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %Equal.ref, @T.as_type.as.EqWith.impl.Equal.4(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.2]
// CHECK:STDOUT:   %bound_method.loc13_23.7: <bound method> = bound_method %int_42, %T.as_type.as.EqWith.impl.Equal.specific_fn [concrete = constants.%bound_method.fae3aa.2]
// CHECK:STDOUT:   %impl.elem0.loc13_19: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc13_19.1: <bound method> = bound_method %int_42, %impl.elem0.loc13_19 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.81c]
// CHECK:STDOUT:   %specific_fn.loc13_19: <specific function> = specific_function %impl.elem0.loc13_19, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc13_19.2: <bound method> = bound_method %int_42, %specific_fn.loc13_19 [concrete = constants.%bound_method.98e]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_19: init %i32 = call %bound_method.loc13_19.2(%int_42) [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %.loc13_19.2: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_19 [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %.loc13_19.3: %i32 = converted %int_42, %.loc13_19.2 [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc13_23.7(%.loc13_19.3, %.loc13_23.9)
// CHECK:STDOUT:   %.loc13_23.11: bool = value_of_initializer %T.as_type.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc13_23.12: bool = converted %T.as_type.as.EqWith.impl.Equal.call, %.loc13_23.11
// CHECK:STDOUT:   br !.loc13_23.2(%.loc13_23.12)
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc13_23.2:
// CHECK:STDOUT:   %.loc13_23.13: bool = block_arg !.loc13_23.2
// CHECK:STDOUT:   if %.loc13_23.13 br !.loc13_23.3 else br !.loc13_23.4
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc13_23.3:
// CHECK:STDOUT:   %b.ref: bool = name_ref b, %b
// CHECK:STDOUT:   if %b.ref br !.loc13_28 else br !.loc13_23.4
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc13_28:
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc13_43: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc13_43.1: <bound method> = bound_method %int_1, %impl.elem0.loc13_43 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282]
// CHECK:STDOUT:   %specific_fn.loc13_43: <specific function> = specific_function %impl.elem0.loc13_43, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc13_43.2: <bound method> = bound_method %int_1, %specific_fn.loc13_43 [concrete = constants.%bound_method.3bd]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_43: init %i32 = call %bound_method.loc13_43.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc13_43: init %i32 = converted %int_1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_43 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   return %.loc13_43
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc13_23.4:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %value.patt: %pattern_type.d94 = value_binding_pattern value [concrete = constants.%value.patt.1b5]
// CHECK:STDOUT:     %.loc14_24: %pattern_type.6e0 = tuple_pattern (%value.patt) [concrete = constants.%.11c]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0.loc14: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc14_31.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc14_31.1: <bound method> = bound_method %int_0.loc14, %impl.elem0.loc14_31.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837]
// CHECK:STDOUT:   %specific_fn.loc14_31.1: <specific function> = specific_function %impl.elem0.loc14_31.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc14_31.2: <bound method> = bound_method %int_0.loc14, %specific_fn.loc14_31.1 [concrete = constants.%bound_method.ff6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14: init %u1 = call %bound_method.loc14_31.2(%int_0.loc14) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc14_31.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc14 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc14_31.2: %u1 = converted %int_0.loc14, %.loc14_31.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc14_31.3: ref %u1 = class_element_access %r.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc14_31.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc14_31.3: <bound method> = bound_method %.loc14_31.2, %impl.elem0.loc14_31.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc14_31.2: <specific function> = specific_function %impl.elem0.loc14_31.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc14_31.4: <bound method> = bound_method %.loc14_31.2, %specific_fn.loc14_31.2 [concrete = constants.%bound_method.cee]
// CHECK:STDOUT:   %.loc14_31.4: %u1 = acquire_value %.loc14_31.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc14: init bool = call %bound_method.loc14_31.4(%.loc14_31.2, %.loc14_31.4)
// CHECK:STDOUT:   %.loc14_31.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc14
// CHECK:STDOUT:   %.loc14_31.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc14, %.loc14_31.5
// CHECK:STDOUT:   if %.loc14_31.6 br !match.case.then else br !match.case.else
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then:
// CHECK:STDOUT:   %.loc14_31.7: ref %.855 = class_element_access %r.ref, element1
// CHECK:STDOUT:   %.loc14_31.8: ref %tuple.type.294 = class_element_access %.loc14_31.7, element0
// CHECK:STDOUT:   %tuple.elem0.loc14: ref %i32 = tuple_access %.loc14_31.8, element0
// CHECK:STDOUT:   %.loc14_31.9: %i32 = acquire_value %tuple.elem0.loc14
// CHECK:STDOUT:   %i32.loc14: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %value: %i32 = wrapper_binding value, %.loc14_31.9
// CHECK:STDOUT:   %value.ref: %i32 = name_ref value, %value
// CHECK:STDOUT:   %impl.elem0.loc14_43: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc14_43.1: <bound method> = bound_method %value.ref, %impl.elem0.loc14_43
// CHECK:STDOUT:   %specific_fn.loc14_43: <specific function> = specific_function %impl.elem0.loc14_43, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc14_43.2: <bound method> = bound_method %value.ref, %specific_fn.loc14_43
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc14_43.2(%value.ref)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else:
// CHECK:STDOUT:   %int_0.loc15: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc15: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc15_26.1: <bound method> = bound_method %int_0.loc15, %impl.elem0.loc15 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.762]
// CHECK:STDOUT:   %specific_fn.loc15: <specific function> = specific_function %impl.elem0.loc15, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc15_26.2: <bound method> = bound_method %int_0.loc15, %specific_fn.loc15 [concrete = constants.%bound_method.036]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15: init %i32 = call %bound_method.loc15_26.2(%int_0.loc15) [concrete = constants.%int_0.753]
// CHECK:STDOUT:   %.loc15: init %i32 = converted %int_0.loc15, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc15 [concrete = constants.%int_0.753]
// CHECK:STDOUT:   return %.loc15
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- single_alternative.carbon = $single_alternative
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Boxed: type = class_type @Boxed [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.8b8: type = custom_layout_type {size=4, align=4, .Only@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %pattern_type.379: type = pattern_type %Boxed [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.95d: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.95d) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet.95d [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %v.param_patt: %pattern_type.379 = value_param_pattern [concrete]
// CHECK:STDOUT:   %v.patt: %pattern_type.379 = wrapper_binding_pattern v, %v.param_patt [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_7.29f: Core.IntLiteral = int_value 7 [concrete]
// CHECK:STDOUT:   %tuple.type.985: type = tuple_type (Core.IntLiteral) [concrete]
// CHECK:STDOUT:   %pattern_type.adb: type = pattern_type %tuple.type.985 [concrete]
// CHECK:STDOUT:   %.820: %pattern_type.adb = tuple_pattern (@F.%expr_patt) [concrete]
// CHECK:STDOUT:   %EqWith.type.2bc: type = facet_type <@EqWith, @EqWith(%i32)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.81c7d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %T.f16: %ImplicitAs.type.81c7d0.1 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.f29d5f.1: type = fn_type @T.as_type.as.EqWith.impl.Equal.1, @T.as_type.as.EqWith.impl(%N, %T.f16) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.e8c54e.1: %T.as_type.as.EqWith.impl.Equal.type.f29d5f.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.f29d5f.2: type = fn_type @T.as_type.as.EqWith.impl.Equal.2, @T.as_type.as.EqWith.impl(%N, %T.f16) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.e8c54e.2: %T.as_type.as.EqWith.impl.Equal.type.f29d5f.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.1bb: <witness> = impl_witness imports.%EqWith.impl_witness_table.44b, @T.as_type.as.EqWith.impl(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %EqWith.facet.6ce: %EqWith.type.2bc = facet_value Core.IntLiteral, (%EqWith.impl_witness.1bb) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.a4d: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%i32, %EqWith.facet.6ce) [concrete]
// CHECK:STDOUT:   %.318: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.a4d, %EqWith.facet.6ce [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.386128.1: type = fn_type @T.as_type.as.EqWith.impl.Equal.2, @T.as_type.as.EqWith.impl(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.567520.1: %T.as_type.as.EqWith.impl.Equal.type.386128.1 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.type.386128.2: type = fn_type @T.as_type.as.EqWith.impl.Equal.1, @T.as_type.as.EqWith.impl(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.567520.2: %T.as_type.as.EqWith.impl.Equal.type.386128.2 = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.a694ad.1: <bound method> = bound_method %int_7.29f, %T.as_type.as.EqWith.impl.Equal.567520.2 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.1: <specific function> = specific_function %T.as_type.as.EqWith.impl.Equal.567520.2, @T.as_type.as.EqWith.impl.Equal.1(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %bound_method.ebd987.1: <bound method> = bound_method %int_7.29f, %T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound.a694ad.2: <bound method> = bound_method %int_7.29f, %T.as_type.as.EqWith.impl.Equal.567520.1 [concrete]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.2: <specific function> = specific_function %T.as_type.as.EqWith.impl.Equal.567520.1, @T.as_type.as.EqWith.impl.Equal.2(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %bound_method.ebd987.2: <bound method> = bound_method %int_7.29f, %T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.2 [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5f1: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.a5e: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_7.a13: %i32 = int_value 7 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.3bd: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %x.patt.16f: %pattern_type.d94 = value_binding_pattern x [concrete]
// CHECK:STDOUT:   %pattern_type.6e0: type = pattern_type %tuple.type.294 [concrete]
// CHECK:STDOUT:   %.3cd: %pattern_type.6e0 = tuple_pattern (%x.patt.16f) [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %Negate.type: type = facet_type <@Negate> [concrete]
// CHECK:STDOUT:   %Negate.impl_witness: <witness> = impl_witness imports.%Negate.impl_witness_table [concrete]
// CHECK:STDOUT:   %Negate.facet: %Negate.type = facet_value Core.IntLiteral, (%Negate.impl_witness) [concrete]
// CHECK:STDOUT:   %Negate.WithSelf.Op.type.02e: type = fn_type @Negate.WithSelf.Op, @Negate.WithSelf(%Negate.facet) [concrete]
// CHECK:STDOUT:   %.2ac: type = fn_type_with_self_type %Negate.WithSelf.Op.type.02e, %Negate.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.type: type = fn_type @Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op: %Core.IntLiteral.as.Negate.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.Negate.impl.Op [concrete]
// CHECK:STDOUT:   %int_-1.638: Core.IntLiteral = int_value -1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.6bf: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.b4c: <bound method> = bound_method %int_-1.638, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_-1.782: %i32 = int_value -1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.75e9: @T.as_type.as.EqWith.impl.%T.as_type.as.EqWith.impl.Equal.type.2 (%T.as_type.as.EqWith.impl.Equal.type.f29d5f.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.EqWith.impl.%T.as_type.as.EqWith.impl.Equal.2 (constants.%T.as_type.as.EqWith.impl.Equal.e8c54e.1)]
// CHECK:STDOUT:   %Core.import_ref.be3 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.44b = impl_witness_table (%Core.import_ref.75e9, %Core.import_ref.be3), @T.as_type.as.EqWith.impl [concrete]
// CHECK:STDOUT:   %Core.Equal.e4a: @T.as_type.as.EqWith.impl.%T.as_type.as.EqWith.impl.Equal.type.1 (%T.as_type.as.EqWith.impl.Equal.type.f29d5f.2) = import_ref Core//prelude/types/int, Equal, loaded [symbolic = @T.as_type.as.EqWith.impl.%T.as_type.as.EqWith.impl.Equal.1 (constants.%T.as_type.as.EqWith.impl.Equal.e8c54e.2)]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.import_ref.abd9 = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9c34: %Core.IntLiteral.as.Negate.impl.Op.type = import_ref Core//prelude/operators/arithmetic, loc{{\d+_\d+}}, loaded [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %Negate.impl_witness_table = impl_witness_table (%Core.import_ref.abd9, %Core.import_ref.9c34), @Core.IntLiteral.as.Negate.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %v.param_patt: %pattern_type.379 = value_param_pattern [concrete = constants.%v.param_patt]
// CHECK:STDOUT:     %v.patt: %pattern_type.379 = wrapper_binding_pattern v, %v.param_patt [concrete = constants.%v.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc11 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc11: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc11: Core.Form = init_form %i32.loc11 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %v.param: %Boxed = value_param call_param0
// CHECK:STDOUT:     %Boxed.ref: type = name_ref Boxed, file.%Boxed.decl [concrete = constants.%Boxed]
// CHECK:STDOUT:     %v: %Boxed = wrapper_binding v, %v.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%v.param: %Boxed) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %v.ref: %Boxed = name_ref v, %v
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.dc0 = expr_pattern %int_7 in [concrete] {
// CHECK:STDOUT:       %int_7: Core.IntLiteral = int_value 7 [concrete = constants.%int_7.29f]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %.loc13_16.3: %pattern_type.adb = tuple_pattern (%expr_patt) [concrete = constants.%.820]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc13_19.1: ref %.8b8 = class_element_access %v.ref, element1
// CHECK:STDOUT:   %.loc13_19.2: ref %tuple.type.294 = class_element_access %.loc13_19.1, element0
// CHECK:STDOUT:   %tuple.elem0.loc13: ref %i32 = tuple_access %.loc13_19.2, element0
// CHECK:STDOUT:   %int_7: Core.IntLiteral = int_value 7 [concrete = constants.%int_7.29f]
// CHECK:STDOUT:   %impl.elem0.loc13_19: %.318 = impl_witness_access constants.%EqWith.impl_witness.1bb, element0 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.567520.2]
// CHECK:STDOUT:   %bound_method.loc13_19.1: <bound method> = bound_method %int_7, %impl.elem0.loc13_19 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.bound.a694ad.1]
// CHECK:STDOUT:   %specific_fn.loc13_19: <specific function> = specific_function %impl.elem0.loc13_19, @T.as_type.as.EqWith.impl.Equal.1(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.1]
// CHECK:STDOUT:   %bound_method.loc13_19.2: <bound method> = bound_method %int_7, %specific_fn.loc13_19 [concrete = constants.%bound_method.ebd987.1]
// CHECK:STDOUT:   %.loc13_19.3: %i32 = acquire_value %tuple.elem0.loc13
// CHECK:STDOUT:   %.loc13_19.4: %T.as_type.as.EqWith.impl.Equal.type.386128.1 = specific_constant imports.%Core.Equal.e4a, @T.as_type.as.EqWith.impl(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.567520.1]
// CHECK:STDOUT:   %Equal.ref: %T.as_type.as.EqWith.impl.Equal.type.386128.1 = name_ref Equal, %.loc13_19.4 [concrete = constants.%T.as_type.as.EqWith.impl.Equal.567520.1]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.bound: <bound method> = bound_method %int_7, %Equal.ref [concrete = constants.%T.as_type.as.EqWith.impl.Equal.bound.a694ad.2]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %Equal.ref, @T.as_type.as.EqWith.impl.Equal.2(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%T.as_type.as.EqWith.impl.Equal.specific_fn.c4b49b.2]
// CHECK:STDOUT:   %bound_method.loc13_19.3: <bound method> = bound_method %int_7, %T.as_type.as.EqWith.impl.Equal.specific_fn [concrete = constants.%bound_method.ebd987.2]
// CHECK:STDOUT:   %impl.elem0.loc13_16: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc13_16.1: <bound method> = bound_method %int_7, %impl.elem0.loc13_16 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5f1]
// CHECK:STDOUT:   %specific_fn.loc13_16: <specific function> = specific_function %impl.elem0.loc13_16, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc13_16.2: <bound method> = bound_method %int_7, %specific_fn.loc13_16 [concrete = constants.%bound_method.a5e]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_16: init %i32 = call %bound_method.loc13_16.2(%int_7) [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc13_16.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_16 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc13_16.2: %i32 = converted %int_7, %.loc13_16.1 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc13_19.3(%.loc13_16.2, %.loc13_19.3)
// CHECK:STDOUT:   %.loc13_19.5: bool = value_of_initializer %T.as_type.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc13_19.6: bool = converted %T.as_type.as.EqWith.impl.Equal.call, %.loc13_19.5
// CHECK:STDOUT:   if %.loc13_19.6 br !match.case.then.loc13 else br !match.case.else.loc13
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc13:
// CHECK:STDOUT:   %int_1.loc13: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc13_32: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc13_32.1: <bound method> = bound_method %int_1.loc13, %impl.elem0.loc13_32 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282]
// CHECK:STDOUT:   %specific_fn.loc13_32: <specific function> = specific_function %impl.elem0.loc13_32, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc13_32.2: <bound method> = bound_method %int_1.loc13, %specific_fn.loc13_32 [concrete = constants.%bound_method.3bd]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_32: init %i32 = call %bound_method.loc13_32.2(%int_1.loc13) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc13_32: init %i32 = converted %int_1.loc13, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_32 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   return %.loc13_32
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc13:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %x.patt: %pattern_type.d94 = value_binding_pattern x [concrete = constants.%x.patt.16f]
// CHECK:STDOUT:     %.loc14_17: %pattern_type.6e0 = tuple_pattern (%x.patt) [concrete = constants.%.3cd]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   if %true br !match.case.then.loc14 else br !match.case.else.loc14
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc14:
// CHECK:STDOUT:   %.loc14_24.1: ref %.8b8 = class_element_access %v.ref, element1
// CHECK:STDOUT:   %.loc14_24.2: ref %tuple.type.294 = class_element_access %.loc14_24.1, element0
// CHECK:STDOUT:   %tuple.elem0.loc14: ref %i32 = tuple_access %.loc14_24.2, element0
// CHECK:STDOUT:   %.loc14_24.3: %i32 = acquire_value %tuple.elem0.loc14
// CHECK:STDOUT:   %i32.loc14: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %x: %i32 = wrapper_binding x, %.loc14_24.3
// CHECK:STDOUT:   %x.ref: %i32 = name_ref x, %x
// CHECK:STDOUT:   %impl.elem0.loc14: %.2b9 = impl_witness_access constants.%Copy.impl_witness.8af, element0 [concrete = constants.%Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:   %bound_method.loc14_36.1: <bound method> = bound_method %x.ref, %impl.elem0.loc14
// CHECK:STDOUT:   %specific_fn.loc14: <specific function> = specific_function %impl.elem0.loc14, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc14_36.2: <bound method> = bound_method %x.ref, %specific_fn.loc14
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc14_36.2(%x.ref)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc14:
// CHECK:STDOUT:   br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT: !match.done:
// CHECK:STDOUT:   %int_1.loc16: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem1: %.2ac = impl_witness_access constants.%Negate.impl_witness, element1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op]
// CHECK:STDOUT:   %bound_method.loc16_10: <bound method> = bound_method %int_1.loc16, %impl.elem1 [concrete = constants.%Core.IntLiteral.as.Negate.impl.Op.bound]
// CHECK:STDOUT:   %Core.IntLiteral.as.Negate.impl.Op.call: init Core.IntLiteral = call %bound_method.loc16_10(%int_1.loc16) [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %impl.elem0.loc16: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc16_12.1: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %impl.elem0.loc16 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.6bf]
// CHECK:STDOUT:   %specific_fn.loc16: <specific function> = specific_function %impl.elem0.loc16, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc16_12.2: <bound method> = bound_method %Core.IntLiteral.as.Negate.impl.Op.call, %specific_fn.loc16 [concrete = constants.%bound_method.b4c]
// CHECK:STDOUT:   %.loc16_10.1: Core.IntLiteral = value_of_initializer %Core.IntLiteral.as.Negate.impl.Op.call [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %.loc16_10.2: Core.IntLiteral = converted %Core.IntLiteral.as.Negate.impl.Op.call, %.loc16_10.1 [concrete = constants.%int_-1.638]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16: init %i32 = call %bound_method.loc16_12.2(%.loc16_10.2) [concrete = constants.%int_-1.782]
// CHECK:STDOUT:   %.loc16_12: init %i32 = converted %Core.IntLiteral.as.Negate.impl.Op.call, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc16 [concrete = constants.%int_-1.782]
// CHECK:STDOUT:   return %.loc16_12
// CHECK:STDOUT: }
// CHECK:STDOUT:
