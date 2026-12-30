// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/variadics/tuple_segment_destroy.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/variadics/tuple_segment_destroy.carbon

// --- var.carbon
library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn F[... each T: Core.Copy & Core.Destroy](t: (... each T)) {
  var unused u: (... each T) = t;
}
//@dump-sem-ir-end

fn Call() {
  //@dump-sem-ir-begin
  F((1 as i32, true));
  //@dump-sem-ir-end
}

// --- let_from_call.carbon
library "[[@TEST_NAME]]";

fn G[... each T: Core.Copy & Core.Destroy](t: (... each T)) -> (... each T) {
  return t;
}

//@dump-sem-ir-begin
fn F[... each T: Core.Copy & Core.Destroy](t: (... each T)) {
  let unused u: (... each T) = G(t);
}
//@dump-sem-ir-end

// --- discarded_result.carbon
library "[[@TEST_NAME]]";

fn G[... each T: Core.Copy & Core.Destroy](t: (... each T)) -> (... each T) {
  return t;
}

//@dump-sem-ir-begin
fn F[... each T: Core.Copy & Core.Destroy](t: (... each T)) {
  G(t);
}
//@dump-sem-ir-end

// --- fail_missing_destroy.carbon
library "[[@TEST_NAME]]";

fn F[... each T: Core.Copy](t: (... each T)) {
  // CHECK:STDERR:        ╭─┤ fail_missing_destroy.carbon:[[@LINE+14]]:3
  // CHECK:STDERR: ->     │   var unused u: (... each T) = t;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `(... each T)` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Destroy`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/destroy.carbon
  // CHECK:STDERR:        │ fn SelfDestruct[T: Destroy](ref t: T) {
  // CHECK:STDERR:        ·    ──────┬─────
  // CHECK:STDERR:        ·          ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·             │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused u: (... each T) = t;
}

fn G[... each T: Core.Copy](t: (... each T)) -> (... each T) {
  return t;
}

fn H[... each T: Core.Copy](t: (... each T)) {
  // CHECK:STDERR:        ╭─┤ fail_missing_destroy.carbon:[[@LINE+14]]:3
  // CHECK:STDERR: ->     │   G(t);
  // CHECK:STDERR:        ·   ┳━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot convert type `(... each T)` into type implementing
  // CHECK:STDERR:        ·      ┃        `Core.Destroy`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/destroy.carbon
  // CHECK:STDERR:        │ fn SelfDestruct[T: Destroy](ref t: T) {
  // CHECK:STDERR:        ·    ──────┬─────
  // CHECK:STDERR:        ·          ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·             │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  G(t);
}

// CHECK:STDOUT: --- var.carbon = $var
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %BitAndWith.type.a06: type = generic_interface_type @BitAndWith [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %BitAndWith.generic: %BitAndWith.type.a06 = struct_value () [concrete]
// CHECK:STDOUT:   %BitAndWith.type.968: type = facet_type <@BitAndWith, @BitAndWith(type)> [concrete]
// CHECK:STDOUT:   %BitAndWith.impl_witness: <witness> = impl_witness imports.%BitAndWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %BitAndWith.facet: %BitAndWith.type.968 = facet_value type, (%BitAndWith.impl_witness) [concrete]
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.type.cc7: type = fn_type @BitAndWith.WithSelf.Op, @BitAndWith.WithSelf(type, %BitAndWith.facet) [concrete]
// CHECK:STDOUT:   %.b2b: type = fn_type_with_self_type %BitAndWith.WithSelf.Op.type.cc7, %BitAndWith.facet [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.type: type = fn_type @type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op: %type.as.BitAndWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.bound: <bound method> = bound_method %Copy.type, %type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.b5f: type = pack_type %facet_type.130, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.b3d: type = pattern_type %pack_type.b5f [symbolic]
// CHECK:STDOUT:   %T.patt.afc: %pattern_type.b3d = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.30d: %pack_type.b5f = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %.cc0: %pattern_type.b3d = pack_expansion_pattern %T.patt.afc, %arity.patt [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %.25cc: %facet_type.130 = pack_element %T.30d, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.8b2: type = tuple_type (%pack_type.b5f) [symbolic]
// CHECK:STDOUT:   %tuple.bd5: %tuple.type.8b2 = tuple_value (%T.30d) [symbolic]
// CHECK:STDOUT:   %pack_type.3fc: type = pack_type %T.30d, %arity [symbolic]
// CHECK:STDOUT:   %tuple.type.c60: type = tuple_type (%pack_type.3fc) [symbolic]
// CHECK:STDOUT:   %pattern_type.b6a: type = pattern_type %tuple.type.c60 [symbolic]
// CHECK:STDOUT:   %t.param_patt.feb: %pattern_type.b6a = value_param_pattern [symbolic]
// CHECK:STDOUT:   %t.patt.6a8: %pattern_type.b6a = wrapper_binding_pattern t, %t.param_patt.feb [symbolic]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.2f3: <witness> = require_complete_type %tuple.type.c60 [symbolic]
// CHECK:STDOUT:   %u.patt.cf4: %pattern_type.b6a = ref_binding_pattern u [symbolic]
// CHECK:STDOUT:   %u.var_patt.cd9: %pattern_type.b6a = var_pattern %u.patt.cf4 [symbolic]
// CHECK:STDOUT:   %pack_type.8be: type = pack_type %Copy.type, %arity [symbolic]
// CHECK:STDOUT:   %T.8c5: %pack_type.8be = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Copy.impl.Op.type.565: type = fn_type @tuple.type.as.Copy.impl.Op, @tuple.type.as.Copy.impl(%arity, %T.8c5) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.Copy.impl.Op.9ce: %tuple.type.as.Copy.impl.Op.type.565 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.409: <witness> = lookup_impl_witness %tuple.type.c60, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet.3a8: %Copy.type = facet_value %tuple.type.c60, (%Copy.lookup_impl_witness.409) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.808: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.3a8) [symbolic]
// CHECK:STDOUT:   %.73d: type = fn_type_with_self_type %Copy.WithSelf.Op.type.808, %Copy.facet.3a8 [symbolic]
// CHECK:STDOUT:   %impl.elem0.f7b: %.73d = impl_witness_access %Copy.lookup_impl_witness.409, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.2e9: <specific function> = specific_impl_function %impl.elem0.f7b, @Copy.WithSelf.Op(%Copy.facet.3a8) [symbolic]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.484: <witness> = lookup_impl_witness %tuple.type.c60, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.8e6: <witness> = lookup_impl_witness %tuple.type.c60, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet.432: %Destroy.type = facet_value %tuple.type.c60, (%DestroyImpl.lookup_impl_witness.484, %SubobjectDestroy.lookup_impl_witness.8e6) [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %As.type.116: type = generic_interface_type @As [concrete]
// CHECK:STDOUT:   %As.generic: %As.type.116 = struct_value () [concrete]
// CHECK:STDOUT:   %As.type.f78: type = facet_type <@As, @As(%i32)> [concrete]
// CHECK:STDOUT:   %To.586: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.465: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl.22c(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.34c: %Core.IntLiteral.as.As.impl.Convert.type.465 = struct_value () [symbolic]
// CHECK:STDOUT:   %As.impl_witness.80f: <witness> = impl_witness imports.%As.impl_witness_table.8db, @Core.IntLiteral.as.As.impl.22c(%int_32) [concrete]
// CHECK:STDOUT:   %As.facet: %As.type.f78 = facet_value Core.IntLiteral, (%As.impl_witness.80f) [concrete]
// CHECK:STDOUT:   %As.WithSelf.Convert.type.8a5: type = fn_type @As.WithSelf.Convert, @As.WithSelf(%i32, %As.facet) [concrete]
// CHECK:STDOUT:   %.70d: type = fn_type_with_self_type %As.WithSelf.Convert.type.8a5, %As.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.type.feb: type = fn_type @Core.IntLiteral.as.As.impl.Convert, @Core.IntLiteral.as.As.impl.22c(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.4c9: %Core.IntLiteral.as.As.impl.Convert.type.feb = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.As.impl.Convert.4c9 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.As.impl.Convert.4c9, @Core.IntLiteral.as.As.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.As.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc11_8.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.6ec: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.ac2: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.6ec) [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %tuple.type.2e0: type = tuple_type (%i32, bool) [concrete]
// CHECK:STDOUT:   %tuple.afa: %tuple.type.2e0 = tuple_value (%int_1.68a, %true) [concrete]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %pack_type.b7f: type = pack_type type, %int_2 [concrete]
// CHECK:STDOUT:   %.c87: %pack_type.b7f = pack_value (%i32, bool) [concrete]
// CHECK:STDOUT:   %pack_type.c46: type = pack_type %facet_type.130, %int_2 [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %facet_value.1c0: %facet_type.130 = facet_value %i32, (%Copy.impl_witness.2b9, %DestroyImpl.impl_witness.ac2, %custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.d17: <witness> = impl_witness imports.%Copy.impl_witness_table.99c [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc11_21.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.172: %SubobjectDestroy.type = facet_value bool, (%custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.656: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.172) [concrete]
// CHECK:STDOUT:   %facet_value.675: %facet_type.130 = facet_value bool, (%Copy.impl_witness.d17, %DestroyImpl.impl_witness.656, %custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %.404: %pack_type.c46 = pack_value (%facet_value.1c0, %facet_value.675) [concrete]
// CHECK:STDOUT:   %pattern_type.f86: type = pattern_type %pack_type.c46 [concrete]
// CHECK:STDOUT:   %T.patt.286: %pattern_type.f86 = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %.097: %pattern_type.f86 = pack_expansion_pattern %T.patt.286, %arity.patt [symbolic]
// CHECK:STDOUT:   %.61f: %facet_type.130 = pack_element %.404, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.ac5: type = tuple_type (%facet_type.130, %facet_type.130) [concrete]
// CHECK:STDOUT:   %tuple.e71: %tuple.type.ac5 = tuple_value (%facet_value.1c0, %facet_value.675) [concrete]
// CHECK:STDOUT:   %pack_type.d01: type = pack_type %.404, %int_2 [concrete]
// CHECK:STDOUT:   %pattern_type.e6a: type = pattern_type %tuple.type.2e0 [concrete]
// CHECK:STDOUT:   %t.param_patt.a08: %pattern_type.e6a = value_param_pattern [concrete]
// CHECK:STDOUT:   %t.patt.15b: %pattern_type.e6a = wrapper_binding_pattern t, %t.param_patt.a08 [concrete]
// CHECK:STDOUT:   %F.specific_fn: <specific function> = specific_function %F, @F(%int_2, %.404) [concrete]
// CHECK:STDOUT:   %complete_type.7cb: <witness> = complete_type_witness %tuple.type.2e0 [concrete]
// CHECK:STDOUT:   %u.patt.4eb: %pattern_type.e6a = ref_binding_pattern u [concrete]
// CHECK:STDOUT:   %u.var_patt.c3e: %pattern_type.e6a = var_pattern %u.patt.4eb [concrete]
// CHECK:STDOUT:   %pack_type.6fe: type = pack_type %Copy.type, %int_2 [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.facet.ed3: %Copy.type = facet_value bool, (%Copy.impl_witness.d17) [concrete]
// CHECK:STDOUT:   %.d92: %pack_type.6fe = pack_value (%Copy.facet.35a, %Copy.facet.ed3) [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.b61: <witness> = impl_witness imports.%Copy.impl_witness_table.c73, @tuple.type.as.Copy.impl(%int_2, %.d92) [concrete]
// CHECK:STDOUT:   %Copy.facet.cf1: %Copy.type = facet_value %tuple.type.2e0, (%Copy.impl_witness.b61) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0cf: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.cf1) [concrete]
// CHECK:STDOUT:   %.8dc: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0cf, %Copy.facet.cf1 [concrete]
// CHECK:STDOUT:   %tuple.type.as.Copy.impl.Op.type.025: type = fn_type @tuple.type.as.Copy.impl.Op, @tuple.type.as.Copy.impl(%int_2, %.d92) [concrete]
// CHECK:STDOUT:   %tuple.type.as.Copy.impl.Op.431: %tuple.type.as.Copy.impl.Op.type.025 = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %tuple.type.as.Copy.impl.Op.431, @tuple.type.as.Copy.impl.Op(%int_2, %.d92) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.5: type = fn_type @SubobjectDestroy.WithSelf.Op.loc5 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.5: %SubobjectDestroy.WithSelf.Op.type.2cb159.5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.5: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.5), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.ce3: %SubobjectDestroy.type = facet_value %tuple.type.2e0, (%custom_witness.d60edf.5) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.25b: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.ce3) [concrete]
// CHECK:STDOUT:   %Destroy.facet.aa4: %Destroy.type = facet_value %tuple.type.2e0, (%DestroyImpl.impl_witness.25b, %custom_witness.d60edf.5) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.3e1: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.aa4) [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.type: type = fn_type @bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op: %bool.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .BitAndWith = %Core.BitAndWith
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .As = %Core.As
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.BitAndWith: %BitAndWith.type.a06 = import_ref Core//prelude/operators/bitwise, BitAndWith, loaded [concrete = constants.%BitAndWith.generic]
// CHECK:STDOUT:   %Core.import_ref.992 = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.ed7: %type.as.BitAndWith.impl.Op.type = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, loaded [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:   %BitAndWith.impl_witness_table = impl_witness_table (%Core.import_ref.992, %Core.import_ref.ed7), @type.as.BitAndWith.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.c02: @tuple.type.as.Copy.impl.%tuple.type.as.Copy.impl.Op.type (%tuple.type.as.Copy.impl.Op.type.565) = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [symbolic = @tuple.type.as.Copy.impl.%tuple.type.as.Copy.impl.Op (constants.%tuple.type.as.Copy.impl.Op.9ce)]
// CHECK:STDOUT:   %Copy.impl_witness_table.c73 = impl_witness_table (%Core.import_ref.c02), @tuple.type.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.As: %As.type.116 = import_ref Core//prelude/operators/as, As, loaded [concrete = constants.%As.generic]
// CHECK:STDOUT:   %Core.import_ref.b99: @Core.IntLiteral.as.As.impl.22c.%Core.IntLiteral.as.As.impl.Convert.type (%Core.IntLiteral.as.As.impl.Convert.type.465) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.As.impl.22c.%Core.IntLiteral.as.As.impl.Convert (constants.%Core.IntLiteral.as.As.impl.Convert.34c)]
// CHECK:STDOUT:   %As.impl_witness_table.8db = impl_witness_table (%Core.import_ref.b99), @Core.IntLiteral.as.As.impl.22c [concrete]
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.613: %bool.as.Copy.impl.Op.type = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.99c = impl_witness_table (%Core.import_ref.613), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %arity.patt.loc4_6.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc4_6.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc4_16.1: @F.%pattern_type.loc4_16 (%pattern_type.b3d) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc4_16.2 (constants.%T.patt.afc)]
// CHECK:STDOUT:     %.loc4_6.1: @F.%pattern_type.loc4_16 (%pattern_type.b3d) = pack_expansion_pattern %T.patt.loc4_16.1, %arity.patt.loc4_6.1 [symbolic = %.loc4_6.2 (constants.%.cc0)]
// CHECK:STDOUT:     %t.param_patt.loc4_45.1: @F.%pattern_type.loc4_45 (%pattern_type.b6a) = value_param_pattern [symbolic = %t.param_patt.loc4_45.2 (constants.%t.param_patt.feb)]
// CHECK:STDOUT:     %t.patt.loc4_45.1: @F.%pattern_type.loc4_45 (%pattern_type.b6a) = wrapper_binding_pattern t, %t.param_patt.loc4_45.1 [symbolic = %t.patt.loc4_45.2 (constants.%t.patt.6a8)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %arity.loc4_6.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc4_6.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc4_28.1: type = splice_block %.loc4_28.3 [concrete = constants.%facet_type.130] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref.loc4_18: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:       %Core.ref.loc4_30: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Destroy.ref: type = name_ref Destroy, imports.%Core.Destroy [concrete = constants.%Destroy.type]
// CHECK:STDOUT:       %impl.elem1: %.b2b = impl_witness_access constants.%BitAndWith.impl_witness, element1 [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:       %bound_method.loc4: <bound method> = bound_method %Copy.ref, %impl.elem1 [concrete = constants.%type.as.BitAndWith.impl.Op.bound]
// CHECK:STDOUT:       %type.as.BitAndWith.impl.Op.call: init type = call %bound_method.loc4(%Copy.ref, %Destroy.ref) [concrete = constants.%facet_type.130]
// CHECK:STDOUT:       %.loc4_28.2: type = value_of_initializer %type.as.BitAndWith.impl.Op.call [concrete = constants.%facet_type.130]
// CHECK:STDOUT:       %.loc4_28.3: type = converted %type.as.BitAndWith.impl.Op.call, %.loc4_28.2 [concrete = constants.%facet_type.130]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc4_16.2: @F.%pack_type.loc4_16 (%pack_type.b5f) = symbolic_binding T, 1 [symbolic = %T.loc4_16.1 (constants.%T.30d)]
// CHECK:STDOUT:     %t.param: @F.%tuple.type.loc4_58.2 (%tuple.type.c60) = value_param call_param0
// CHECK:STDOUT:     %.loc4_58.1: type = splice_block %.loc4_58.3 [symbolic = %tuple.type.loc4_58.2 (constants.%tuple.type.c60)] {
// CHECK:STDOUT:       %.loc4_58.2: @F.%tuple.type.loc4_58.1 (%tuple.type.8b2) = tuple_literal (constants.%T.30d) [symbolic = %tuple (constants.%tuple.bd5)]
// CHECK:STDOUT:       %.loc4_58.3: type = converted %.loc4_58.2, constants.%tuple.type.c60 [symbolic = %tuple.type.loc4_58.2 (constants.%tuple.type.c60)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %t: @F.%tuple.type.loc4_58.2 (%tuple.type.c60) = wrapper_binding t, %t.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%arity.loc4_6.2: Core.IntLiteral, %T.loc4_16.2: @F.%pack_type.loc4_16 (%pack_type.b5f)) {
// CHECK:STDOUT:   %arity.patt.loc4_6.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc4_6.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc4_6.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc4_6.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc4_16: type = pack_type constants.%facet_type.130, %arity.loc4_6.1 [symbolic = %pack_type.loc4_16 (constants.%pack_type.b5f)]
// CHECK:STDOUT:   %pattern_type.loc4_16: type = pattern_type %pack_type.loc4_16 [symbolic = %pattern_type.loc4_16 (constants.%pattern_type.b3d)]
// CHECK:STDOUT:   %T.patt.loc4_16.2: @F.%pattern_type.loc4_16 (%pattern_type.b3d) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc4_16.2 (constants.%T.patt.afc)]
// CHECK:STDOUT:   %T.loc4_16.1: @F.%pack_type.loc4_16 (%pack_type.b5f) = symbolic_binding T, 1 [symbolic = %T.loc4_16.1 (constants.%T.30d)]
// CHECK:STDOUT:   %.loc4_6.2: @F.%pattern_type.loc4_16 (%pattern_type.b3d) = pack_expansion_pattern %T.patt.loc4_16.2, %arity.patt.loc4_6.2 [symbolic = %.loc4_6.2 (constants.%.cc0)]
// CHECK:STDOUT:   %.loc4_52.1: Core.IntLiteral = pack_index [symbolic = %.loc4_52.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc4_52.2: %facet_type.130 = pack_element %T.loc4_16.1, %.loc4_52.1 [symbolic = %.loc4_52.2 (constants.%.25cc)]
// CHECK:STDOUT:   %tuple.type.loc4_58.1: type = tuple_type (%pack_type.loc4_16) [symbolic = %tuple.type.loc4_58.1 (constants.%tuple.type.8b2)]
// CHECK:STDOUT:   %tuple: @F.%tuple.type.loc4_58.1 (%tuple.type.8b2) = tuple_value (%T.loc4_16.1) [symbolic = %tuple (constants.%tuple.bd5)]
// CHECK:STDOUT:   %pack_type.loc4_58: type = pack_type %T.loc4_16.1, %arity.loc4_6.1 [symbolic = %pack_type.loc4_58 (constants.%pack_type.3fc)]
// CHECK:STDOUT:   %tuple.type.loc4_58.2: type = tuple_type (%pack_type.loc4_58) [symbolic = %tuple.type.loc4_58.2 (constants.%tuple.type.c60)]
// CHECK:STDOUT:   %pattern_type.loc4_45: type = pattern_type %tuple.type.loc4_58.2 [symbolic = %pattern_type.loc4_45 (constants.%pattern_type.b6a)]
// CHECK:STDOUT:   %t.param_patt.loc4_45.2: @F.%pattern_type.loc4_45 (%pattern_type.b6a) = value_param_pattern [symbolic = %t.param_patt.loc4_45.2 (constants.%t.param_patt.feb)]
// CHECK:STDOUT:   %t.patt.loc4_45.2: @F.%pattern_type.loc4_45 (%pattern_type.b6a) = wrapper_binding_pattern t, %t.param_patt.loc4_45.2 [symbolic = %t.patt.loc4_45.2 (constants.%t.patt.6a8)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %tuple.type.loc4_58.2 [symbolic = %require_complete (constants.%require_complete.2f3)]
// CHECK:STDOUT:   %u.patt.loc5_15.2: @F.%pattern_type.loc4_45 (%pattern_type.b6a) = ref_binding_pattern u [symbolic = %u.patt.loc5_15.2 (constants.%u.patt.cf4)]
// CHECK:STDOUT:   %u.var_patt.loc5_3.2: @F.%pattern_type.loc4_45 (%pattern_type.b6a) = var_pattern %u.patt.loc5_15.2 [symbolic = %u.var_patt.loc5_3.2 (constants.%u.var_patt.cd9)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type.loc4_58.2, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.409)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %tuple.type.loc4_58.2, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet (constants.%Copy.facet.3a8)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.808)]
// CHECK:STDOUT:   %.loc5_32: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet [symbolic = %.loc5_32 (constants.%.73d)]
// CHECK:STDOUT:   %impl.elem0.loc5_32.2: @F.%.loc5_32 (%.73d) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc5_32.2 (constants.%impl.elem0.f7b)]
// CHECK:STDOUT:   %specific_impl_fn.loc5_32.2: <specific function> = specific_impl_function %impl.elem0.loc5_32.2, @Copy.WithSelf.Op(%Copy.facet) [symbolic = %specific_impl_fn.loc5_32.2 (constants.%specific_impl_fn.2e9)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type.loc4_58.2, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.484)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type.loc4_58.2, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.8e6)]
// CHECK:STDOUT:   %Destroy.facet.loc5_3.3: %Destroy.type = facet_value %tuple.type.loc4_58.2, (%DestroyImpl.lookup_impl_witness, %SubobjectDestroy.lookup_impl_witness) [symbolic = %Destroy.facet.loc5_3.3 (constants.%Destroy.facet.432)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%t.param: @F.%tuple.type.loc4_58.2 (%tuple.type.c60)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %u.var: ref @F.%tuple.type.loc4_58.2 (%tuple.type.c60) = var_storage %u.var_patt.loc5_3.1
// CHECK:STDOUT:     %t.ref: @F.%tuple.type.loc4_58.2 (%tuple.type.c60) = name_ref t, %t
// CHECK:STDOUT:     %impl.elem0.loc5_32.1: @F.%.loc5_32 (%.73d) = impl_witness_access constants.%Copy.lookup_impl_witness.409, element0 [symbolic = %impl.elem0.loc5_32.2 (constants.%impl.elem0.f7b)]
// CHECK:STDOUT:     %bound_method.loc5_32.1: <bound method> = bound_method %t.ref, %impl.elem0.loc5_32.1
// CHECK:STDOUT:     %specific_impl_fn.loc5_32.1: <specific function> = specific_impl_function %impl.elem0.loc5_32.1, @Copy.WithSelf.Op(constants.%Copy.facet.3a8) [symbolic = %specific_impl_fn.loc5_32.2 (constants.%specific_impl_fn.2e9)]
// CHECK:STDOUT:     %bound_method.loc5_32.2: <bound method> = bound_method %t.ref, %specific_impl_fn.loc5_32.1
// CHECK:STDOUT:     %.loc5_3.1: ref @F.%tuple.type.loc4_58.2 (%tuple.type.c60) = splice_block %u.var {}
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @F.%tuple.type.loc4_58.2 (%tuple.type.c60) to %.loc5_3.1 = call %bound_method.loc5_32.2(%t.ref)
// CHECK:STDOUT:     %.loc5_3.2: init @F.%tuple.type.loc4_58.2 (%tuple.type.c60) = converted %t.ref, %Copy.WithSelf.Op.call
// CHECK:STDOUT:     assign %u.var, %.loc5_3.2
// CHECK:STDOUT:     %.loc5_28.1: type = splice_block %.loc5_28.3 [symbolic = %tuple.type.loc4_58.2 (constants.%tuple.type.c60)] {
// CHECK:STDOUT:       %.loc5_28.2: @F.%tuple.type.loc4_58.1 (%tuple.type.8b2) = tuple_literal (constants.%T.30d) [symbolic = %tuple (constants.%tuple.bd5)]
// CHECK:STDOUT:       %.loc5_28.3: type = converted %.loc5_28.2, constants.%tuple.type.c60 [symbolic = %tuple.type.loc4_58.2 (constants.%tuple.type.c60)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %u: ref @F.%tuple.type.loc4_58.2 (%tuple.type.c60) = wrapper_binding u, %u.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %u.patt.loc5_15.1: @F.%pattern_type.loc4_45 (%pattern_type.b6a) = ref_binding_pattern u [symbolic = %u.patt.loc5_15.2 (constants.%u.patt.cf4)]
// CHECK:STDOUT:       %u.var_patt.loc5_3.1: @F.%pattern_type.loc4_45 (%pattern_type.b6a) = var_pattern %u.patt.loc5_15.1 [symbolic = %u.var_patt.loc5_3.2 (constants.%u.var_patt.cd9)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Destroy.facet.loc5_3.1: %Destroy.type = facet_value constants.%tuple.type.c60, (constants.%DestroyImpl.lookup_impl_witness.484, constants.%SubobjectDestroy.lookup_impl_witness.8e6) [symbolic = %Destroy.facet.loc5_3.3 (constants.%Destroy.facet.432)]
// CHECK:STDOUT:     %.loc5_3.3: %Destroy.type = converted constants.%tuple.type.c60, %Destroy.facet.loc5_3.1 [symbolic = %Destroy.facet.loc5_3.3 (constants.%Destroy.facet.432)]
// CHECK:STDOUT:     %Destroy.facet.loc5_3.2: %Destroy.type = facet_value constants.%tuple.type.c60, (constants.%DestroyImpl.lookup_impl_witness.484, constants.%SubobjectDestroy.lookup_impl_witness.8e6) [symbolic = %Destroy.facet.loc5_3.3 (constants.%Destroy.facet.432)]
// CHECK:STDOUT:     %.loc5_3.4: %Destroy.type = converted constants.%tuple.type.c60, %Destroy.facet.loc5_3.2 [symbolic = %Destroy.facet.loc5_3.3 (constants.%Destroy.facet.432)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%u.var)
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Call() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %F.ref: %F.type = name_ref F, file.%F.decl [concrete = constants.%F]
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %impl.elem0: %.70d = impl_witness_access constants.%As.impl_witness.80f, element0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.4c9]
// CHECK:STDOUT:   %bound_method.loc11_8.1: <bound method> = bound_method %int_1, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.As.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.As.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc11_8.2: <bound method> = bound_method %int_1, %specific_fn [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.As.impl.Convert.call: init %i32 = call %bound_method.loc11_8.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc11_8.1: %i32 = value_of_initializer %Core.IntLiteral.as.As.impl.Convert.call [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc11_8.2: %i32 = converted %int_1, %.loc11_8.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %.loc11_20.1: %tuple.type.2e0 = tuple_literal (%.loc11_8.2, %true) [concrete = constants.%tuple.afa]
// CHECK:STDOUT:   %int_2.loc11_21.1: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc11_21.1: %pack_type.b7f = pack_value (constants.%i32, bool) [concrete = constants.%.c87]
// CHECK:STDOUT:   %int_2.loc11_21.2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc11_21.2: %pack_type.b7f = pack_value (constants.%i32, bool) [concrete = constants.%.c87]
// CHECK:STDOUT:   %facet_value.loc11_21.1: %facet_type.130 = facet_value constants.%i32, (constants.%Copy.impl_witness.2b9, constants.%DestroyImpl.impl_witness.ac2, constants.%custom_witness.d60edf.2) [concrete = constants.%facet_value.1c0]
// CHECK:STDOUT:   %.loc11_21.3: %facet_type.130 = converted constants.%i32, %facet_value.loc11_21.1 [concrete = constants.%facet_value.1c0]
// CHECK:STDOUT:   %facet_value.loc11_21.2: %facet_type.130 = facet_value bool, (constants.%Copy.impl_witness.d17, constants.%DestroyImpl.impl_witness.656, constants.%custom_witness.d60edf.3) [concrete = constants.%facet_value.675]
// CHECK:STDOUT:   %.loc11_21.4: %facet_type.130 = converted bool, %facet_value.loc11_21.2 [concrete = constants.%facet_value.675]
// CHECK:STDOUT:   %.loc11_21.5: %pack_type.c46 = pack_value (%.loc11_21.3, %.loc11_21.4) [concrete = constants.%.404]
// CHECK:STDOUT:   %.loc11_21.6: %pack_type.c46 = converted constants.%.c87, %.loc11_21.5 [concrete = constants.%.404]
// CHECK:STDOUT:   %F.specific_fn: <specific function> = specific_function %F.ref, @F(constants.%int_2, constants.%.404) [concrete = constants.%F.specific_fn]
// CHECK:STDOUT:   %tuple: %tuple.type.2e0 = tuple_value (%.loc11_8.2, %true) [concrete = constants.%tuple.afa]
// CHECK:STDOUT:   %.loc11_20.2: %tuple.type.2e0 = converted %.loc11_20.1, %tuple [concrete = constants.%tuple.afa]
// CHECK:STDOUT:   %F.call: init %empty_tuple.type = call %F.specific_fn(%.loc11_20.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_8.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_8.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_21.1(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc11_21.2(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5(%self.param: ref %tuple.type.2e0) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%arity, constants.%T.30d) {
// CHECK:STDOUT:   %arity.patt.loc4_6.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc4_6.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc4_16 => constants.%pack_type.b5f
// CHECK:STDOUT:   %pattern_type.loc4_16 => constants.%pattern_type.b3d
// CHECK:STDOUT:   %T.patt.loc4_16.2 => constants.%T.patt.afc
// CHECK:STDOUT:   %T.loc4_16.1 => constants.%T.30d
// CHECK:STDOUT:   %.loc4_6.2 => constants.%.cc0
// CHECK:STDOUT:   %.loc4_52.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc4_52.2 => constants.%.25cc
// CHECK:STDOUT:   %tuple.type.loc4_58.1 => constants.%tuple.type.8b2
// CHECK:STDOUT:   %tuple => constants.%tuple.bd5
// CHECK:STDOUT:   %pack_type.loc4_58 => constants.%pack_type.3fc
// CHECK:STDOUT:   %tuple.type.loc4_58.2 => constants.%tuple.type.c60
// CHECK:STDOUT:   %pattern_type.loc4_45 => constants.%pattern_type.b6a
// CHECK:STDOUT:   %t.param_patt.loc4_45.2 => constants.%t.param_patt.feb
// CHECK:STDOUT:   %t.patt.loc4_45.2 => constants.%t.patt.6a8
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%int_2, constants.%.404) {
// CHECK:STDOUT:   %arity.patt.loc4_6.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc4_6.1 => constants.%int_2
// CHECK:STDOUT:   %pack_type.loc4_16 => constants.%pack_type.c46
// CHECK:STDOUT:   %pattern_type.loc4_16 => constants.%pattern_type.f86
// CHECK:STDOUT:   %T.patt.loc4_16.2 => constants.%T.patt.286
// CHECK:STDOUT:   %T.loc4_16.1 => constants.%.404
// CHECK:STDOUT:   %.loc4_6.2 => constants.%.097
// CHECK:STDOUT:   %.loc4_52.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc4_52.2 => constants.%.61f
// CHECK:STDOUT:   %tuple.type.loc4_58.1 => constants.%tuple.type.ac5
// CHECK:STDOUT:   %tuple => constants.%tuple.e71
// CHECK:STDOUT:   %pack_type.loc4_58 => constants.%pack_type.d01
// CHECK:STDOUT:   %tuple.type.loc4_58.2 => constants.%tuple.type.2e0
// CHECK:STDOUT:   %pattern_type.loc4_45 => constants.%pattern_type.e6a
// CHECK:STDOUT:   %t.param_patt.loc4_45.2 => constants.%t.param_patt.a08
// CHECK:STDOUT:   %t.patt.loc4_45.2 => constants.%t.patt.15b
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.7cb
// CHECK:STDOUT:   %u.patt.loc5_15.2 => constants.%u.patt.4eb
// CHECK:STDOUT:   %u.var_patt.loc5_3.2 => constants.%u.var_patt.c3e
// CHECK:STDOUT:   %Copy.lookup_impl_witness => constants.%Copy.impl_witness.b61
// CHECK:STDOUT:   %Copy.facet => constants.%Copy.facet.cf1
// CHECK:STDOUT:   %Copy.WithSelf.Op.type => constants.%Copy.WithSelf.Op.type.0cf
// CHECK:STDOUT:   %.loc5_32 => constants.%.8dc
// CHECK:STDOUT:   %impl.elem0.loc5_32.2 => constants.%tuple.type.as.Copy.impl.Op.431
// CHECK:STDOUT:   %specific_impl_fn.loc5_32.2 => constants.%tuple.type.as.Copy.impl.Op.specific_fn
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness => constants.%DestroyImpl.impl_witness.25b
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness => constants.%custom_witness.d60edf.5
// CHECK:STDOUT:   %Destroy.facet.loc5_3.3 => constants.%Destroy.facet.aa4
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.3e1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- let_from_call.carbon = $let_from_call
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %BitAndWith.type.a06: type = generic_interface_type @BitAndWith [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %BitAndWith.generic: %BitAndWith.type.a06 = struct_value () [concrete]
// CHECK:STDOUT:   %BitAndWith.type.968: type = facet_type <@BitAndWith, @BitAndWith(type)> [concrete]
// CHECK:STDOUT:   %BitAndWith.impl_witness: <witness> = impl_witness imports.%BitAndWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %BitAndWith.facet: %BitAndWith.type.968 = facet_value type, (%BitAndWith.impl_witness) [concrete]
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.type.cc7: type = fn_type @BitAndWith.WithSelf.Op, @BitAndWith.WithSelf(type, %BitAndWith.facet) [concrete]
// CHECK:STDOUT:   %.b2b: type = fn_type_with_self_type %BitAndWith.WithSelf.Op.type.cc7, %BitAndWith.facet [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.type: type = fn_type @type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op: %type.as.BitAndWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.bound: <bound method> = bound_method %Copy.type, %type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.b5f: type = pack_type %facet_type.130, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.b3d: type = pattern_type %pack_type.b5f [symbolic]
// CHECK:STDOUT:   %T.patt.afc: %pattern_type.b3d = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.30d: %pack_type.b5f = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %.cc0: %pattern_type.b3d = pack_expansion_pattern %T.patt.afc, %arity.patt [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %.25c: %facet_type.130 = pack_element %T.30d, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.8b2: type = tuple_type (%pack_type.b5f) [symbolic]
// CHECK:STDOUT:   %tuple.bd5: %tuple.type.8b2 = tuple_value (%T.30d) [symbolic]
// CHECK:STDOUT:   %pack_type.3fc: type = pack_type %T.30d, %arity [symbolic]
// CHECK:STDOUT:   %tuple.type.c60: type = tuple_type (%pack_type.3fc) [symbolic]
// CHECK:STDOUT:   %pattern_type.b6a: type = pattern_type %tuple.type.c60 [symbolic]
// CHECK:STDOUT:   %t.param_patt.feb: %pattern_type.b6a = value_param_pattern [symbolic]
// CHECK:STDOUT:   %t.patt.6a8: %pattern_type.b6a = wrapper_binding_pattern t, %t.param_patt.feb [symbolic]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.2f3: <witness> = require_complete_type %tuple.type.c60 [symbolic]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %u.patt: %pattern_type.b6a = value_binding_pattern u [symbolic]
// CHECK:STDOUT:   %G.specific_fn: <specific function> = specific_function %G, @G(%arity, %T.30d) [symbolic]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.484: <witness> = lookup_impl_witness %tuple.type.c60, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.8e6: <witness> = lookup_impl_witness %tuple.type.c60, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %tuple.type.c60, (%DestroyImpl.lookup_impl_witness.484, %SubobjectDestroy.lookup_impl_witness.8e6) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .BitAndWith = %Core.BitAndWith
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.BitAndWith: %BitAndWith.type.a06 = import_ref Core//prelude/operators/bitwise, BitAndWith, loaded [concrete = constants.%BitAndWith.generic]
// CHECK:STDOUT:   %Core.import_ref.992 = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.ed7: %type.as.BitAndWith.impl.Op.type = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, loaded [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:   %BitAndWith.impl_witness_table = impl_witness_table (%Core.import_ref.992, %Core.import_ref.ed7), @type.as.BitAndWith.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %arity.patt.loc8_6.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc8_6.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc8_16.1: @F.%pattern_type.loc8_16 (%pattern_type.b3d) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc8_16.2 (constants.%T.patt.afc)]
// CHECK:STDOUT:     %.loc8_6.1: @F.%pattern_type.loc8_16 (%pattern_type.b3d) = pack_expansion_pattern %T.patt.loc8_16.1, %arity.patt.loc8_6.1 [symbolic = %.loc8_6.2 (constants.%.cc0)]
// CHECK:STDOUT:     %t.param_patt.loc8_45.1: @F.%pattern_type.loc8_45 (%pattern_type.b6a) = value_param_pattern [symbolic = %t.param_patt.loc8_45.2 (constants.%t.param_patt.feb)]
// CHECK:STDOUT:     %t.patt.loc8_45.1: @F.%pattern_type.loc8_45 (%pattern_type.b6a) = wrapper_binding_pattern t, %t.param_patt.loc8_45.1 [symbolic = %t.patt.loc8_45.2 (constants.%t.patt.6a8)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %arity.loc8_6.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc8_6.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc8_28.1: type = splice_block %.loc8_28.3 [concrete = constants.%facet_type.130] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref.loc8_18: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:       %Core.ref.loc8_30: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Destroy.ref: type = name_ref Destroy, imports.%Core.Destroy [concrete = constants.%Destroy.type]
// CHECK:STDOUT:       %impl.elem1: %.b2b = impl_witness_access constants.%BitAndWith.impl_witness, element1 [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:       %bound_method: <bound method> = bound_method %Copy.ref, %impl.elem1 [concrete = constants.%type.as.BitAndWith.impl.Op.bound]
// CHECK:STDOUT:       %type.as.BitAndWith.impl.Op.call: init type = call %bound_method(%Copy.ref, %Destroy.ref) [concrete = constants.%facet_type.130]
// CHECK:STDOUT:       %.loc8_28.2: type = value_of_initializer %type.as.BitAndWith.impl.Op.call [concrete = constants.%facet_type.130]
// CHECK:STDOUT:       %.loc8_28.3: type = converted %type.as.BitAndWith.impl.Op.call, %.loc8_28.2 [concrete = constants.%facet_type.130]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc8_16.2: @F.%pack_type.loc8_16 (%pack_type.b5f) = symbolic_binding T, 1 [symbolic = %T.loc8_16.1 (constants.%T.30d)]
// CHECK:STDOUT:     %t.param: @F.%tuple.type.loc8_58.2 (%tuple.type.c60) = value_param call_param0
// CHECK:STDOUT:     %.loc8_58.1: type = splice_block %.loc8_58.3 [symbolic = %tuple.type.loc8_58.2 (constants.%tuple.type.c60)] {
// CHECK:STDOUT:       %.loc8_58.2: @F.%tuple.type.loc8_58.1 (%tuple.type.8b2) = tuple_literal (constants.%T.30d) [symbolic = %tuple (constants.%tuple.bd5)]
// CHECK:STDOUT:       %.loc8_58.3: type = converted %.loc8_58.2, constants.%tuple.type.c60 [symbolic = %tuple.type.loc8_58.2 (constants.%tuple.type.c60)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %t: @F.%tuple.type.loc8_58.2 (%tuple.type.c60) = wrapper_binding t, %t.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%arity.loc8_6.2: Core.IntLiteral, %T.loc8_16.2: @F.%pack_type.loc8_16 (%pack_type.b5f)) {
// CHECK:STDOUT:   %arity.patt.loc8_6.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc8_6.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc8_6.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc8_6.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc8_16: type = pack_type constants.%facet_type.130, %arity.loc8_6.1 [symbolic = %pack_type.loc8_16 (constants.%pack_type.b5f)]
// CHECK:STDOUT:   %pattern_type.loc8_16: type = pattern_type %pack_type.loc8_16 [symbolic = %pattern_type.loc8_16 (constants.%pattern_type.b3d)]
// CHECK:STDOUT:   %T.patt.loc8_16.2: @F.%pattern_type.loc8_16 (%pattern_type.b3d) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc8_16.2 (constants.%T.patt.afc)]
// CHECK:STDOUT:   %T.loc8_16.1: @F.%pack_type.loc8_16 (%pack_type.b5f) = symbolic_binding T, 1 [symbolic = %T.loc8_16.1 (constants.%T.30d)]
// CHECK:STDOUT:   %.loc8_6.2: @F.%pattern_type.loc8_16 (%pattern_type.b3d) = pack_expansion_pattern %T.patt.loc8_16.2, %arity.patt.loc8_6.2 [symbolic = %.loc8_6.2 (constants.%.cc0)]
// CHECK:STDOUT:   %.loc8_52.1: Core.IntLiteral = pack_index [symbolic = %.loc8_52.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc8_52.2: %facet_type.130 = pack_element %T.loc8_16.1, %.loc8_52.1 [symbolic = %.loc8_52.2 (constants.%.25c)]
// CHECK:STDOUT:   %tuple.type.loc8_58.1: type = tuple_type (%pack_type.loc8_16) [symbolic = %tuple.type.loc8_58.1 (constants.%tuple.type.8b2)]
// CHECK:STDOUT:   %tuple: @F.%tuple.type.loc8_58.1 (%tuple.type.8b2) = tuple_value (%T.loc8_16.1) [symbolic = %tuple (constants.%tuple.bd5)]
// CHECK:STDOUT:   %pack_type.loc8_58: type = pack_type %T.loc8_16.1, %arity.loc8_6.1 [symbolic = %pack_type.loc8_58 (constants.%pack_type.3fc)]
// CHECK:STDOUT:   %tuple.type.loc8_58.2: type = tuple_type (%pack_type.loc8_58) [symbolic = %tuple.type.loc8_58.2 (constants.%tuple.type.c60)]
// CHECK:STDOUT:   %pattern_type.loc8_45: type = pattern_type %tuple.type.loc8_58.2 [symbolic = %pattern_type.loc8_45 (constants.%pattern_type.b6a)]
// CHECK:STDOUT:   %t.param_patt.loc8_45.2: @F.%pattern_type.loc8_45 (%pattern_type.b6a) = value_param_pattern [symbolic = %t.param_patt.loc8_45.2 (constants.%t.param_patt.feb)]
// CHECK:STDOUT:   %t.patt.loc8_45.2: @F.%pattern_type.loc8_45 (%pattern_type.b6a) = wrapper_binding_pattern t, %t.param_patt.loc8_45.2 [symbolic = %t.patt.loc8_45.2 (constants.%t.patt.6a8)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %tuple.type.loc8_58.2 [symbolic = %require_complete (constants.%require_complete.2f3)]
// CHECK:STDOUT:   %u.patt.loc9_15.2: @F.%pattern_type.loc8_45 (%pattern_type.b6a) = value_binding_pattern u [symbolic = %u.patt.loc9_15.2 (constants.%u.patt)]
// CHECK:STDOUT:   %G.specific_fn.loc9_32.2: <specific function> = specific_function constants.%G, @G(%arity.loc8_6.1, %T.loc8_16.1) [symbolic = %G.specific_fn.loc9_32.2 (constants.%G.specific_fn)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type.loc8_58.2, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.484)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type.loc8_58.2, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.8e6)]
// CHECK:STDOUT:   %Destroy.facet.loc9_35.3: %Destroy.type = facet_value %tuple.type.loc8_58.2, (%DestroyImpl.lookup_impl_witness, %SubobjectDestroy.lookup_impl_witness) [symbolic = %Destroy.facet.loc9_35.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%t.param: @F.%tuple.type.loc8_58.2 (%tuple.type.c60)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %G.ref: %G.type = name_ref G, file.%G.decl [concrete = constants.%G]
// CHECK:STDOUT:     %t.ref: @F.%tuple.type.loc8_58.2 (%tuple.type.c60) = name_ref t, %t
// CHECK:STDOUT:     %G.specific_fn.loc9_32.1: <specific function> = specific_function %G.ref, @G(constants.%arity, constants.%T.30d) [symbolic = %G.specific_fn.loc9_32.2 (constants.%G.specific_fn)]
// CHECK:STDOUT:     %.loc9_35.1: ref @F.%tuple.type.loc8_58.2 (%tuple.type.c60) = temporary_storage
// CHECK:STDOUT:     %G.call: init @F.%tuple.type.loc8_58.2 (%tuple.type.c60) to %.loc9_35.1 = call %G.specific_fn.loc9_32.1(%t.ref)
// CHECK:STDOUT:     %.loc9_35.2: ref @F.%tuple.type.loc8_58.2 (%tuple.type.c60) = temporary %.loc9_35.1, %G.call
// CHECK:STDOUT:     %.loc9_35.3: ref @F.%tuple.type.loc8_58.2 (%tuple.type.c60) = converted %G.call, %.loc9_35.2
// CHECK:STDOUT:     %.loc9_35.4: @F.%tuple.type.loc8_58.2 (%tuple.type.c60) = acquire_value %.loc9_35.3
// CHECK:STDOUT:     %.loc9_28.1: type = splice_block %.loc9_28.3 [symbolic = %tuple.type.loc8_58.2 (constants.%tuple.type.c60)] {
// CHECK:STDOUT:       %.loc9_28.2: @F.%tuple.type.loc8_58.1 (%tuple.type.8b2) = tuple_literal (constants.%T.30d) [symbolic = %tuple (constants.%tuple.bd5)]
// CHECK:STDOUT:       %.loc9_28.3: type = converted %.loc9_28.2, constants.%tuple.type.c60 [symbolic = %tuple.type.loc8_58.2 (constants.%tuple.type.c60)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %u: @F.%tuple.type.loc8_58.2 (%tuple.type.c60) = wrapper_binding u, %.loc9_35.4
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %u.patt.loc9_15.1: @F.%pattern_type.loc8_45 (%pattern_type.b6a) = value_binding_pattern u [symbolic = %u.patt.loc9_15.2 (constants.%u.patt)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %Destroy.facet.loc9_35.1: %Destroy.type = facet_value constants.%tuple.type.c60, (constants.%DestroyImpl.lookup_impl_witness.484, constants.%SubobjectDestroy.lookup_impl_witness.8e6) [symbolic = %Destroy.facet.loc9_35.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:     %.loc9_35.5: %Destroy.type = converted constants.%tuple.type.c60, %Destroy.facet.loc9_35.1 [symbolic = %Destroy.facet.loc9_35.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:     %Destroy.facet.loc9_35.2: %Destroy.type = facet_value constants.%tuple.type.c60, (constants.%DestroyImpl.lookup_impl_witness.484, constants.%SubobjectDestroy.lookup_impl_witness.8e6) [symbolic = %Destroy.facet.loc9_35.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:     %.loc9_35.6: %Destroy.type = converted constants.%tuple.type.c60, %Destroy.facet.loc9_35.2 [symbolic = %Destroy.facet.loc9_35.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc9_35.2)
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%arity, constants.%T.30d) {
// CHECK:STDOUT:   %arity.patt.loc8_6.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc8_6.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc8_16 => constants.%pack_type.b5f
// CHECK:STDOUT:   %pattern_type.loc8_16 => constants.%pattern_type.b3d
// CHECK:STDOUT:   %T.patt.loc8_16.2 => constants.%T.patt.afc
// CHECK:STDOUT:   %T.loc8_16.1 => constants.%T.30d
// CHECK:STDOUT:   %.loc8_6.2 => constants.%.cc0
// CHECK:STDOUT:   %.loc8_52.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc8_52.2 => constants.%.25c
// CHECK:STDOUT:   %tuple.type.loc8_58.1 => constants.%tuple.type.8b2
// CHECK:STDOUT:   %tuple => constants.%tuple.bd5
// CHECK:STDOUT:   %pack_type.loc8_58 => constants.%pack_type.3fc
// CHECK:STDOUT:   %tuple.type.loc8_58.2 => constants.%tuple.type.c60
// CHECK:STDOUT:   %pattern_type.loc8_45 => constants.%pattern_type.b6a
// CHECK:STDOUT:   %t.param_patt.loc8_45.2 => constants.%t.param_patt.feb
// CHECK:STDOUT:   %t.patt.loc8_45.2 => constants.%t.patt.6a8
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- discarded_result.carbon = $discarded_result
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %BitAndWith.type.a06: type = generic_interface_type @BitAndWith [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %BitAndWith.generic: %BitAndWith.type.a06 = struct_value () [concrete]
// CHECK:STDOUT:   %BitAndWith.type.968: type = facet_type <@BitAndWith, @BitAndWith(type)> [concrete]
// CHECK:STDOUT:   %BitAndWith.impl_witness: <witness> = impl_witness imports.%BitAndWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %BitAndWith.facet: %BitAndWith.type.968 = facet_value type, (%BitAndWith.impl_witness) [concrete]
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.type.cc7: type = fn_type @BitAndWith.WithSelf.Op, @BitAndWith.WithSelf(type, %BitAndWith.facet) [concrete]
// CHECK:STDOUT:   %.b2b: type = fn_type_with_self_type %BitAndWith.WithSelf.Op.type.cc7, %BitAndWith.facet [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.type: type = fn_type @type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op: %type.as.BitAndWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.bound: <bound method> = bound_method %Copy.type, %type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %pattern_type.dc0: type = pattern_type Core.IntLiteral [concrete]
// CHECK:STDOUT:   %arity.patt: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %pack_type.b5f: type = pack_type %facet_type.130, %arity [symbolic]
// CHECK:STDOUT:   %pattern_type.b3d: type = pattern_type %pack_type.b5f [symbolic]
// CHECK:STDOUT:   %T.patt.afc: %pattern_type.b3d = symbolic_binding_pattern T, 1 [symbolic]
// CHECK:STDOUT:   %T.30d: %pack_type.b5f = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %.cc0: %pattern_type.b3d = pack_expansion_pattern %T.patt.afc, %arity.patt [symbolic]
// CHECK:STDOUT:   %.4ee: Core.IntLiteral = pack_index [symbolic]
// CHECK:STDOUT:   %.25c: %facet_type.130 = pack_element %T.30d, %.4ee [symbolic]
// CHECK:STDOUT:   %tuple.type.8b2: type = tuple_type (%pack_type.b5f) [symbolic]
// CHECK:STDOUT:   %tuple.bd5: %tuple.type.8b2 = tuple_value (%T.30d) [symbolic]
// CHECK:STDOUT:   %pack_type.3fc: type = pack_type %T.30d, %arity [symbolic]
// CHECK:STDOUT:   %tuple.type.c60: type = tuple_type (%pack_type.3fc) [symbolic]
// CHECK:STDOUT:   %pattern_type.b6a: type = pattern_type %tuple.type.c60 [symbolic]
// CHECK:STDOUT:   %t.param_patt.feb: %pattern_type.b6a = value_param_pattern [symbolic]
// CHECK:STDOUT:   %t.patt.6a8: %pattern_type.b6a = wrapper_binding_pattern t, %t.param_patt.feb [symbolic]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.2f3: <witness> = require_complete_type %tuple.type.c60 [symbolic]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %G.specific_fn: <specific function> = specific_function %G, @G(%arity, %T.30d) [symbolic]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.484: <witness> = lookup_impl_witness %tuple.type.c60, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.8e6: <witness> = lookup_impl_witness %tuple.type.c60, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %tuple.type.c60, (%DestroyImpl.lookup_impl_witness.484, %SubobjectDestroy.lookup_impl_witness.8e6) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .BitAndWith = %Core.BitAndWith
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SelfDestruct = %Core.SelfDestruct
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.BitAndWith: %BitAndWith.type.a06 = import_ref Core//prelude/operators/bitwise, BitAndWith, loaded [concrete = constants.%BitAndWith.generic]
// CHECK:STDOUT:   %Core.import_ref.992 = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.ed7: %type.as.BitAndWith.impl.Op.type = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, loaded [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:   %BitAndWith.impl_witness_table = impl_witness_table (%Core.import_ref.992, %Core.import_ref.ed7), @type.as.BitAndWith.impl [concrete]
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SelfDestruct: %SelfDestruct.type = import_ref Core//prelude/destroy, SelfDestruct, loaded [concrete = constants.%SelfDestruct]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %arity.patt.loc8_6.1: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc8_6.2 (constants.%arity.patt)]
// CHECK:STDOUT:     %T.patt.loc8_16.1: @F.%pattern_type.loc8_16 (%pattern_type.b3d) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc8_16.2 (constants.%T.patt.afc)]
// CHECK:STDOUT:     %.loc8_6.1: @F.%pattern_type.loc8_16 (%pattern_type.b3d) = pack_expansion_pattern %T.patt.loc8_16.1, %arity.patt.loc8_6.1 [symbolic = %.loc8_6.2 (constants.%.cc0)]
// CHECK:STDOUT:     %t.param_patt.loc8_45.1: @F.%pattern_type.loc8_45 (%pattern_type.b6a) = value_param_pattern [symbolic = %t.param_patt.loc8_45.2 (constants.%t.param_patt.feb)]
// CHECK:STDOUT:     %t.patt.loc8_45.1: @F.%pattern_type.loc8_45 (%pattern_type.b6a) = wrapper_binding_pattern t, %t.param_patt.loc8_45.1 [symbolic = %t.patt.loc8_45.2 (constants.%t.patt.6a8)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %arity.loc8_6.2: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc8_6.1 (constants.%arity)]
// CHECK:STDOUT:     %.loc8_28.1: type = splice_block %.loc8_28.3 [concrete = constants.%facet_type.130] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref.loc8_18: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:       %Core.ref.loc8_30: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Destroy.ref: type = name_ref Destroy, imports.%Core.Destroy [concrete = constants.%Destroy.type]
// CHECK:STDOUT:       %impl.elem1: %.b2b = impl_witness_access constants.%BitAndWith.impl_witness, element1 [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:       %bound_method: <bound method> = bound_method %Copy.ref, %impl.elem1 [concrete = constants.%type.as.BitAndWith.impl.Op.bound]
// CHECK:STDOUT:       %type.as.BitAndWith.impl.Op.call: init type = call %bound_method(%Copy.ref, %Destroy.ref) [concrete = constants.%facet_type.130]
// CHECK:STDOUT:       %.loc8_28.2: type = value_of_initializer %type.as.BitAndWith.impl.Op.call [concrete = constants.%facet_type.130]
// CHECK:STDOUT:       %.loc8_28.3: type = converted %type.as.BitAndWith.impl.Op.call, %.loc8_28.2 [concrete = constants.%facet_type.130]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc8_16.2: @F.%pack_type.loc8_16 (%pack_type.b5f) = symbolic_binding T, 1 [symbolic = %T.loc8_16.1 (constants.%T.30d)]
// CHECK:STDOUT:     %t.param: @F.%tuple.type.loc8_58.2 (%tuple.type.c60) = value_param call_param0
// CHECK:STDOUT:     %.loc8_58.1: type = splice_block %.loc8_58.3 [symbolic = %tuple.type.loc8_58.2 (constants.%tuple.type.c60)] {
// CHECK:STDOUT:       %.loc8_58.2: @F.%tuple.type.loc8_58.1 (%tuple.type.8b2) = tuple_literal (constants.%T.30d) [symbolic = %tuple (constants.%tuple.bd5)]
// CHECK:STDOUT:       %.loc8_58.3: type = converted %.loc8_58.2, constants.%tuple.type.c60 [symbolic = %tuple.type.loc8_58.2 (constants.%tuple.type.c60)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %t: @F.%tuple.type.loc8_58.2 (%tuple.type.c60) = wrapper_binding t, %t.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%arity.loc8_6.2: Core.IntLiteral, %T.loc8_16.2: @F.%pack_type.loc8_16 (%pack_type.b5f)) {
// CHECK:STDOUT:   %arity.patt.loc8_6.2: %pattern_type.dc0 = symbolic_binding_pattern <pack arity>, 0 [symbolic = %arity.patt.loc8_6.2 (constants.%arity.patt)]
// CHECK:STDOUT:   %arity.loc8_6.1: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic = %arity.loc8_6.1 (constants.%arity)]
// CHECK:STDOUT:   %pack_type.loc8_16: type = pack_type constants.%facet_type.130, %arity.loc8_6.1 [symbolic = %pack_type.loc8_16 (constants.%pack_type.b5f)]
// CHECK:STDOUT:   %pattern_type.loc8_16: type = pattern_type %pack_type.loc8_16 [symbolic = %pattern_type.loc8_16 (constants.%pattern_type.b3d)]
// CHECK:STDOUT:   %T.patt.loc8_16.2: @F.%pattern_type.loc8_16 (%pattern_type.b3d) = symbolic_binding_pattern T, 1 [symbolic = %T.patt.loc8_16.2 (constants.%T.patt.afc)]
// CHECK:STDOUT:   %T.loc8_16.1: @F.%pack_type.loc8_16 (%pack_type.b5f) = symbolic_binding T, 1 [symbolic = %T.loc8_16.1 (constants.%T.30d)]
// CHECK:STDOUT:   %.loc8_6.2: @F.%pattern_type.loc8_16 (%pattern_type.b3d) = pack_expansion_pattern %T.patt.loc8_16.2, %arity.patt.loc8_6.2 [symbolic = %.loc8_6.2 (constants.%.cc0)]
// CHECK:STDOUT:   %.loc8_52.1: Core.IntLiteral = pack_index [symbolic = %.loc8_52.1 (constants.%.4ee)]
// CHECK:STDOUT:   %.loc8_52.2: %facet_type.130 = pack_element %T.loc8_16.1, %.loc8_52.1 [symbolic = %.loc8_52.2 (constants.%.25c)]
// CHECK:STDOUT:   %tuple.type.loc8_58.1: type = tuple_type (%pack_type.loc8_16) [symbolic = %tuple.type.loc8_58.1 (constants.%tuple.type.8b2)]
// CHECK:STDOUT:   %tuple: @F.%tuple.type.loc8_58.1 (%tuple.type.8b2) = tuple_value (%T.loc8_16.1) [symbolic = %tuple (constants.%tuple.bd5)]
// CHECK:STDOUT:   %pack_type.loc8_58: type = pack_type %T.loc8_16.1, %arity.loc8_6.1 [symbolic = %pack_type.loc8_58 (constants.%pack_type.3fc)]
// CHECK:STDOUT:   %tuple.type.loc8_58.2: type = tuple_type (%pack_type.loc8_58) [symbolic = %tuple.type.loc8_58.2 (constants.%tuple.type.c60)]
// CHECK:STDOUT:   %pattern_type.loc8_45: type = pattern_type %tuple.type.loc8_58.2 [symbolic = %pattern_type.loc8_45 (constants.%pattern_type.b6a)]
// CHECK:STDOUT:   %t.param_patt.loc8_45.2: @F.%pattern_type.loc8_45 (%pattern_type.b6a) = value_param_pattern [symbolic = %t.param_patt.loc8_45.2 (constants.%t.param_patt.feb)]
// CHECK:STDOUT:   %t.patt.loc8_45.2: @F.%pattern_type.loc8_45 (%pattern_type.b6a) = wrapper_binding_pattern t, %t.param_patt.loc8_45.2 [symbolic = %t.patt.loc8_45.2 (constants.%t.patt.6a8)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %tuple.type.loc8_58.2 [symbolic = %require_complete (constants.%require_complete.2f3)]
// CHECK:STDOUT:   %G.specific_fn.loc9_3.2: <specific function> = specific_function constants.%G, @G(%arity.loc8_6.1, %T.loc8_16.1) [symbolic = %G.specific_fn.loc9_3.2 (constants.%G.specific_fn)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type.loc8_58.2, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.484)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %tuple.type.loc8_58.2, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.8e6)]
// CHECK:STDOUT:   %Destroy.facet.loc9_6.3: %Destroy.type = facet_value %tuple.type.loc8_58.2, (%DestroyImpl.lookup_impl_witness, %SubobjectDestroy.lookup_impl_witness) [symbolic = %Destroy.facet.loc9_6.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%t.param: @F.%tuple.type.loc8_58.2 (%tuple.type.c60)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %G.ref: %G.type = name_ref G, file.%G.decl [concrete = constants.%G]
// CHECK:STDOUT:     %t.ref: @F.%tuple.type.loc8_58.2 (%tuple.type.c60) = name_ref t, %t
// CHECK:STDOUT:     %G.specific_fn.loc9_3.1: <specific function> = specific_function %G.ref, @G(constants.%arity, constants.%T.30d) [symbolic = %G.specific_fn.loc9_3.2 (constants.%G.specific_fn)]
// CHECK:STDOUT:     %.loc9_6.1: ref @F.%tuple.type.loc8_58.2 (%tuple.type.c60) = temporary_storage
// CHECK:STDOUT:     %G.call: init @F.%tuple.type.loc8_58.2 (%tuple.type.c60) to %.loc9_6.1 = call %G.specific_fn.loc9_3.1(%t.ref)
// CHECK:STDOUT:     %.loc9_6.2: ref @F.%tuple.type.loc8_58.2 (%tuple.type.c60) = temporary %.loc9_6.1, %G.call
// CHECK:STDOUT:     %Destroy.facet.loc9_6.1: %Destroy.type = facet_value constants.%tuple.type.c60, (constants.%DestroyImpl.lookup_impl_witness.484, constants.%SubobjectDestroy.lookup_impl_witness.8e6) [symbolic = %Destroy.facet.loc9_6.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:     %.loc9_6.3: %Destroy.type = converted constants.%tuple.type.c60, %Destroy.facet.loc9_6.1 [symbolic = %Destroy.facet.loc9_6.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:     %Destroy.facet.loc9_6.2: %Destroy.type = facet_value constants.%tuple.type.c60, (constants.%DestroyImpl.lookup_impl_witness.484, constants.%SubobjectDestroy.lookup_impl_witness.8e6) [symbolic = %Destroy.facet.loc9_6.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:     %.loc9_6.4: %Destroy.type = converted constants.%tuple.type.c60, %Destroy.facet.loc9_6.2 [symbolic = %Destroy.facet.loc9_6.3 (constants.%Destroy.facet)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc9_6.2)
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%arity, constants.%T.30d) {
// CHECK:STDOUT:   %arity.patt.loc8_6.2 => constants.%arity.patt
// CHECK:STDOUT:   %arity.loc8_6.1 => constants.%arity
// CHECK:STDOUT:   %pack_type.loc8_16 => constants.%pack_type.b5f
// CHECK:STDOUT:   %pattern_type.loc8_16 => constants.%pattern_type.b3d
// CHECK:STDOUT:   %T.patt.loc8_16.2 => constants.%T.patt.afc
// CHECK:STDOUT:   %T.loc8_16.1 => constants.%T.30d
// CHECK:STDOUT:   %.loc8_6.2 => constants.%.cc0
// CHECK:STDOUT:   %.loc8_52.1 => constants.%.4ee
// CHECK:STDOUT:   %.loc8_52.2 => constants.%.25c
// CHECK:STDOUT:   %tuple.type.loc8_58.1 => constants.%tuple.type.8b2
// CHECK:STDOUT:   %tuple => constants.%tuple.bd5
// CHECK:STDOUT:   %pack_type.loc8_58 => constants.%pack_type.3fc
// CHECK:STDOUT:   %tuple.type.loc8_58.2 => constants.%tuple.type.c60
// CHECK:STDOUT:   %pattern_type.loc8_45 => constants.%pattern_type.b6a
// CHECK:STDOUT:   %t.param_patt.loc8_45.2 => constants.%t.param_patt.feb
// CHECK:STDOUT:   %t.patt.loc8_45.2 => constants.%t.patt.6a8
// CHECK:STDOUT: }
// CHECK:STDOUT:
