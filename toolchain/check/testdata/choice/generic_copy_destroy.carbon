// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/choice/generic_copy_destroy.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/choice/generic_copy_destroy.carbon

// Copy and destruction of a generic choice whose self is symbolic: the copy and
// destroy witnesses are built per specific, not in the generic, and the payload
// rule that makes that safe is checked per specific.

// --- symbolic_var.carbon
library "[[@TEST_NAME]]";

choice Opt(T: type) {
  Some(value: T),
  None
}

//@dump-sem-ir-begin
fn Keep[T: type](o: Opt(T)) -> Opt(T) {
  var local: Opt(T) = o;
  return local;
}

fn Outer[U: type](o: Opt(U)) -> Opt(U) {
  return Keep(o);
}

fn Run() -> i32 {
  var a: Opt(i32) = Outer(Opt(i32).Some(7));
  match (a) {
    case .Some(v: i32) => { return v - 7; }
    case .None => { return 1; }
  }
  return 2;
}
//@dump-sem-ir-end

// --- adapter_payload.carbon
library "[[@TEST_NAME]]";

class A {
  adapt i32;
  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}

choice Opt(T: type) {
  Some(value: T),
  None
}

fn Keep[T: type](o: Opt(T)) -> Opt(T) {
  var local: Opt(T) = o;
  return local;
}

//@dump-sem-ir-begin
fn Concrete() -> Opt(A) {
  var c: Opt(A) = Opt(A).None;
  return c;
}

fn ThroughGeneric(o: Opt(A)) -> Opt(A) {
  return Keep(o);
}
//@dump-sem-ir-end

// --- fail_nontrivial_through_generic.carbon
library "[[@TEST_NAME]]";

class C {}

choice Opt(T: type) {
  Some(value: T),
  None
}

fn Keep[T: type](o: Opt(T)) -> Opt(T) {
  var local: Opt(T) = o;
  return local;
}

// CHECK:STDERR:        ╭─┤ fail_nontrivial_through_generic.carbon:[[@LINE+13]]:6
// CHECK:STDERR:        │ choice Opt(T: type) {
// CHECK:STDERR:        · ┬────────────────────
// CHECK:STDERR:        · ╰──┤ choice alternative payload type `C` is not trivially copyable and
// CHECK:STDERR:        ·    │ destructible in this specific
// CHECK:STDERR:        ·    │ [ChoicePayloadNotTrivialInSpecific]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn F(o: Opt(C)) -> Opt(C) {
// CHECK:STDERR:        ·      ━━┳━━━━━━
// CHECK:STDERR:        ·        ┗━━┫ error: parameter has incomplete type `Opt(C)` in function definition
// CHECK:STDERR:        ·           ┃        [IncompleteTypeInFunctionParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(o: Opt(C)) -> Opt(C) {
  return Keep(o);
}

// CHECK:STDOUT: --- symbolic_var.carbon = $symbolic_var
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen.e58: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.9a587c.1: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.3a0592.1: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Opt.type: type = parameterized_class_name_type @Opt [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Opt.generic: %Opt.type = struct_value () [concrete]
// CHECK:STDOUT:   %Opt.d9a331.1: type = class_type @Opt, @Opt(%T.67d) [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %.497197.1: Core.Form = init_form %Opt.d9a331.1 [symbolic]
// CHECK:STDOUT:   %pattern_type.b4cad3.1: type = pattern_type %Opt.d9a331.1 [symbolic]
// CHECK:STDOUT:   %return.param_patt.640ff8.1: %pattern_type.b4cad3.1 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.931184.1: %pattern_type.b4cad3.1 = return_slot_pattern %return.param_patt.640ff8.1, %Opt.d9a331.1 [symbolic]
// CHECK:STDOUT:   %Opt.Some.type.4207c6.1: type = fn_type @Opt.Some, @Opt(%T.67d) [symbolic]
// CHECK:STDOUT:   %Opt.Some.360178.1: %Opt.Some.type.4207c6.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %require_complete.3e13d3.1: <witness> = require_complete_type %Opt.d9a331.1 [symbolic]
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
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.470 [concrete]
// CHECK:STDOUT:   %bound_method.47f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %o.param_patt.162f0f.1: %pattern_type.b4cad3.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %o.patt.2892be.1: %pattern_type.b4cad3.1 = wrapper_binding_pattern o, %o.param_patt.162f0f.1 [symbolic]
// CHECK:STDOUT:   %Keep.type: type = fn_type @Keep [concrete]
// CHECK:STDOUT:   %Keep: %Keep.type = struct_value () [concrete]
// CHECK:STDOUT:   %local.patt.840b4a.1: %pattern_type.b4cad3.1 = ref_binding_pattern local [symbolic]
// CHECK:STDOUT:   %local.var_patt.b14276.1: %pattern_type.b4cad3.1 = var_pattern %local.patt.840b4a.1 [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.9e011f.1: <witness> = lookup_impl_witness %Opt.d9a331.1, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet.d3dbfc.1: %Copy.type = facet_value %Opt.d9a331.1, (%Copy.lookup_impl_witness.9e011f.1) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.db7d54.1: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.d3dbfc.1) [symbolic]
// CHECK:STDOUT:   %.c5d36b.1: type = fn_type_with_self_type %Copy.WithSelf.Op.type.db7d54.1, %Copy.facet.d3dbfc.1 [symbolic]
// CHECK:STDOUT:   %impl.elem0.e6cc09.1: %.c5d36b.1 = impl_witness_access %Copy.lookup_impl_witness.9e011f.1, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.94a19a.1: <specific function> = specific_impl_function %impl.elem0.e6cc09.1, @Copy.WithSelf.Op.1(%Copy.facet.d3dbfc.1) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.10a2ef.1: <witness> = lookup_impl_witness %Opt.d9a331.1, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.0358b2.1: <witness> = lookup_impl_witness %Opt.d9a331.1, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet.4cfa51.1: %Destroy.type = facet_value %Opt.d9a331.1, (%DestroyImpl.lookup_impl_witness.10a2ef.1, %SubobjectDestroy.lookup_impl_witness.0358b2.1) [symbolic]
// CHECK:STDOUT:   %U.patt.3a0: %pattern_type.9a587c.1 = symbolic_binding_pattern U, 0 [symbolic]
// CHECK:STDOUT:   %U.67d: type = symbolic_binding U, 0 [symbolic]
// CHECK:STDOUT:   %Opt.d9a331.2: type = class_type @Opt, @Opt(%U.67d) [symbolic]
// CHECK:STDOUT:   %pattern_type.b4cad3.2: type = pattern_type %Opt.d9a331.2 [symbolic]
// CHECK:STDOUT:   %o.param_patt.162f0f.2: %pattern_type.b4cad3.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %o.patt.2892be.2: %pattern_type.b4cad3.2 = wrapper_binding_pattern o, %o.param_patt.162f0f.2 [symbolic]
// CHECK:STDOUT:   %.497197.2: Core.Form = init_form %Opt.d9a331.2 [symbolic]
// CHECK:STDOUT:   %return.param_patt.640ff8.2: %pattern_type.b4cad3.2 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.931184.2: %pattern_type.b4cad3.2 = return_slot_pattern %return.param_patt.640ff8.2, %Opt.d9a331.2 [symbolic]
// CHECK:STDOUT:   %Outer.type: type = fn_type @Outer [concrete]
// CHECK:STDOUT:   %Outer: %Outer.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.3e13d3.2: <witness> = require_complete_type %Opt.d9a331.2 [symbolic]
// CHECK:STDOUT:   %Keep.specific_fn.bd6: <specific function> = specific_function %Keep, @Keep(%U.67d) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Run.type: type = fn_type @Run [concrete]
// CHECK:STDOUT:   %Run: %Run.type = struct_value () [concrete]
// CHECK:STDOUT:   %Opt.90b: type = class_type @Opt, @Opt(%i32) [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.ece: type = custom_layout_type {size=4, align=4, .Some@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.023: type = struct_type {.discriminant: %u1, .payload: %.ece} [concrete]
// CHECK:STDOUT:   %complete_type.fa8: <witness> = complete_type_witness %struct_type.discriminant.payload.023 [concrete]
// CHECK:STDOUT:   %Opt.Some.type.e3a: type = fn_type @Opt.Some, @Opt(%i32) [concrete]
// CHECK:STDOUT:   %Opt.Some.f1e: %Opt.Some.type.e3a = struct_value () [concrete]
// CHECK:STDOUT:   %uninit.96b: %.ece = uninitialized_value [concrete]
// CHECK:STDOUT:   %Opt.val.306: %Opt.90b = struct_value (%int_1.5c2, %uninit.96b) [concrete]
// CHECK:STDOUT:   %pattern_type.52f: type = pattern_type %Opt.90b [concrete]
// CHECK:STDOUT:   %a.patt.853: %pattern_type.52f = ref_binding_pattern a [concrete]
// CHECK:STDOUT:   %a.var_patt: %pattern_type.52f = var_pattern %a.patt.853 [concrete]
// CHECK:STDOUT:   %int_7.29f: Core.IntLiteral = int_value 7 [concrete]
// CHECK:STDOUT:   %.26f: Core.Form = init_form %Opt.90b [concrete]
// CHECK:STDOUT:   %return.param_patt.b9f: %pattern_type.52f = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.d30: %pattern_type.52f = return_slot_pattern %return.param_patt.b9f, %Opt.90b [concrete]
// CHECK:STDOUT:   %Opt.Some.specific_fn: <specific function> = specific_function %Opt.Some.f1e, @Opt.Some(%i32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5f1: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.a5e: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_7.a13: %i32 = int_value 7 [concrete]
// CHECK:STDOUT:   %o.param_patt.491: %pattern_type.52f = value_param_pattern [concrete]
// CHECK:STDOUT:   %o.patt.067: %pattern_type.52f = wrapper_binding_pattern o, %o.param_patt.491 [concrete]
// CHECK:STDOUT:   %Outer.specific_fn: <specific function> = specific_function %Outer, @Outer(%i32) [concrete]
// CHECK:STDOUT:   %v.patt: %pattern_type.d94 = value_binding_pattern v [concrete]
// CHECK:STDOUT:   %pattern_type.6e0: type = pattern_type %tuple.type.294 [concrete]
// CHECK:STDOUT:   %.d4d: %pattern_type.6e0 = tuple_pattern (%v.patt) [concrete]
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
// CHECK:STDOUT:   %SubWith.type.db1: type = facet_type <@SubWith, @SubWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.81c7d0.2: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %U.f16: %ImplicitAs.type.81c7d0.2 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.a5952f.1: type = fn_type @Int.as.SubWith.impl.Op.2, @Int.as.SubWith.impl.c31(%N, %U.f16) [symbolic]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.cec7da.1: %Int.as.SubWith.impl.Op.type.a5952f.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.a5952f.2: type = fn_type @Int.as.SubWith.impl.Op.3, @Int.as.SubWith.impl.c31(%N, %U.f16) [symbolic]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.cec7da.2: %Int.as.SubWith.impl.Op.type.a5952f.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubWith.impl_witness.79f: <witness> = impl_witness imports.%SubWith.impl_witness_table.833, @Int.as.SubWith.impl.c31(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %SubWith.facet.ffd: %SubWith.type.db1 = facet_value %i32, (%SubWith.impl_witness.79f) [concrete]
// CHECK:STDOUT:   %SubWith.WithSelf.Op.type.7a2: type = fn_type @SubWith.WithSelf.Op, @SubWith.WithSelf(Core.IntLiteral, %SubWith.facet.ffd) [concrete]
// CHECK:STDOUT:   %.e31: type = fn_type_with_self_type %SubWith.WithSelf.Op.type.7a2, %SubWith.facet.ffd [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.68921c.1: type = fn_type @Int.as.SubWith.impl.Op.3, @Int.as.SubWith.impl.c31(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.d37a9a.1: %Int.as.SubWith.impl.Op.type.68921c.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.type.68921c.2: type = fn_type @Int.as.SubWith.impl.Op.2, @Int.as.SubWith.impl.c31(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.d37a9a.2: %Int.as.SubWith.impl.Op.type.68921c.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn.4024ef.1: <specific function> = specific_function %Int.as.SubWith.impl.Op.d37a9a.2, @Int.as.SubWith.impl.Op.2(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn.4024ef.2: <specific function> = specific_function %Int.as.SubWith.impl.Op.d37a9a.1, @Int.as.SubWith.impl.Op.3(%int_32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_42.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_42.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_42.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.af1: %SubobjectDestroy.type = facet_value %.ece, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.271: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.af1) [concrete]
// CHECK:STDOUT:   %Destroy.facet.586: %Destroy.type = facet_value %.ece, (%DestroyImpl.impl_witness.271, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b66: %SubobjectDestroy.type = facet_value %u1, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b66) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e08: %Destroy.type = facet_value %u1, (%DestroyImpl.impl_witness.1e5, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_42.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.31e: %SubobjectDestroy.type = facet_value %Opt.90b, (%custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.f72: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.31e) [concrete]
// CHECK:STDOUT:   %Destroy.facet.d90: %Destroy.type = facet_value %Opt.90b, (%DestroyImpl.impl_witness.f72, %custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.f46: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.d90) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.b10: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.d82 [concrete]
// CHECK:STDOUT:   %bound_method.87c: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.3ce [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.3bd: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8a6: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.a55: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %local.patt.840b4a.2: %pattern_type.b4cad3.2 = ref_binding_pattern local [symbolic]
// CHECK:STDOUT:   %local.var_patt.b14276.2: %pattern_type.b4cad3.2 = var_pattern %local.patt.840b4a.2 [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.9e011f.2: <witness> = lookup_impl_witness %Opt.d9a331.2, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet.d3dbfc.2: %Copy.type = facet_value %Opt.d9a331.2, (%Copy.lookup_impl_witness.9e011f.2) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.db7d54.2: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.d3dbfc.2) [symbolic]
// CHECK:STDOUT:   %.c5d36b.2: type = fn_type_with_self_type %Copy.WithSelf.Op.type.db7d54.2, %Copy.facet.d3dbfc.2 [symbolic]
// CHECK:STDOUT:   %impl.elem0.e6cc09.2: %.c5d36b.2 = impl_witness_access %Copy.lookup_impl_witness.9e011f.2, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.94a19a.2: <specific function> = specific_impl_function %impl.elem0.e6cc09.2, @Copy.WithSelf.Op.1(%Copy.facet.d3dbfc.2) [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.10a2ef.2: <witness> = lookup_impl_witness %Opt.d9a331.2, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.0358b2.2: <witness> = lookup_impl_witness %Opt.d9a331.2, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet.4cfa51.2: %Destroy.type = facet_value %Opt.d9a331.2, (%DestroyImpl.lookup_impl_witness.10a2ef.2, %SubobjectDestroy.lookup_impl_witness.0358b2.2) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.11cb13.2: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.4cfa51.2) [symbolic]
// CHECK:STDOUT:   %Keep.specific_fn.e91: <specific function> = specific_function %Keep, @Keep(%i32) [concrete]
// CHECK:STDOUT:   %local.patt.254: %pattern_type.52f = ref_binding_pattern local [concrete]
// CHECK:STDOUT:   %local.var_patt.fc6: %pattern_type.52f = var_pattern %local.patt.254 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7f5: type = fn_type @Copy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.416: %Copy.WithSelf.Op.type.7f5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.bab: <witness> = custom_witness (%Copy.WithSelf.Op.416), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.329: %Copy.type = facet_value %Opt.90b, (%custom_witness.bab) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.84b: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.329) [concrete]
// CHECK:STDOUT:   %.9a2: type = fn_type_with_self_type %Copy.WithSelf.Op.type.84b, %Copy.facet.329 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.685f1: @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.be5) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.bd8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.60e)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.79a = impl_witness_table (%Core.import_ref.685f1), @Core.IntLiteral.as.ImplicitAs.impl.bd8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.import_ref.deb: @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.11d) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.4ed.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.08c)]
// CHECK:STDOUT:   %Core.import_ref.64b = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.2b8 = impl_witness_table (%Core.import_ref.deb, %Core.import_ref.64b), @UInt.as.EqWith.impl.4ed [concrete]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.860: @Int.as.SubWith.impl.c31.%Int.as.SubWith.impl.Op.type.2 (%Int.as.SubWith.impl.Op.type.a5952f.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.SubWith.impl.c31.%Int.as.SubWith.impl.Op.2 (constants.%Int.as.SubWith.impl.Op.cec7da.1)]
// CHECK:STDOUT:   %SubWith.impl_witness_table.833 = impl_witness_table (%Core.import_ref.dcfa65.2, %Core.import_ref.860), @Int.as.SubWith.impl.c31 [concrete]
// CHECK:STDOUT:   %Core.Op.eb5: @Int.as.SubWith.impl.c31.%Int.as.SubWith.impl.Op.type.1 (%Int.as.SubWith.impl.Op.type.a5952f.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.SubWith.impl.c31.%Int.as.SubWith.impl.Op.1 (constants.%Int.as.SubWith.impl.Op.cec7da.2)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %Opt.Some.decl: @Opt.%Opt.Some.type (%Opt.Some.type.4207c6.1) = fn_decl @Opt.Some [symbolic = @Opt.%Opt.Some (constants.%Opt.Some.360178.1)] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Keep.decl: %Keep.type = fn_decl @Keep [concrete = constants.%Keep] {
// CHECK:STDOUT:     %T.patt.loc9_10.1: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc9_10.2 (constants.%T.patt.3a0592.1)]
// CHECK:STDOUT:     %o.param_patt.loc9_19.1: @Keep.%pattern_type (%pattern_type.b4cad3.1) = value_param_pattern [symbolic = %o.param_patt.loc9_19.2 (constants.%o.param_patt.162f0f.1)]
// CHECK:STDOUT:     %o.patt.loc9_19.1: @Keep.%pattern_type (%pattern_type.b4cad3.1) = wrapper_binding_pattern o, %o.param_patt.loc9_19.1 [symbolic = %o.patt.loc9_19.2 (constants.%o.patt.2892be.1)]
// CHECK:STDOUT:     %return.param_patt.loc9_37.1: @Keep.%pattern_type (%pattern_type.b4cad3.1) = out_param_pattern [symbolic = %return.param_patt.loc9_37.2 (constants.%return.param_patt.640ff8.1)]
// CHECK:STDOUT:     %return.patt.loc9_29.1: @Keep.%pattern_type (%pattern_type.b4cad3.1) = return_slot_pattern %return.param_patt.loc9_37.1, %Opt.loc9_37 [symbolic = %return.patt.loc9_29.2 (constants.%return.patt.931184.1)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Opt.ref.loc9_32: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:     %T.ref.loc9_36: type = name_ref T, %T.loc9_10.2 [symbolic = %T.loc9_10.1 (constants.%T.67d)]
// CHECK:STDOUT:     %Opt.loc9_37: type = class_type @Opt, @Opt(constants.%T.67d) [symbolic = %Opt.loc9_26.1 (constants.%Opt.d9a331.1)]
// CHECK:STDOUT:     %.loc9_37.3: Core.Form = init_form %Opt.loc9_37 [symbolic = %.loc9_37.2 (constants.%.497197.1)]
// CHECK:STDOUT:     %.loc9_12.1: type = splice_block %.loc9_12.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %.loc9_12.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc9_10.2: type = symbolic_binding T, 0 [symbolic = %T.loc9_10.1 (constants.%T.67d)]
// CHECK:STDOUT:     %o.param: @Keep.%Opt.loc9_26.1 (%Opt.d9a331.1) = value_param call_param0
// CHECK:STDOUT:     %.loc9_26: type = splice_block %Opt.loc9_26.2 [symbolic = %Opt.loc9_26.1 (constants.%Opt.d9a331.1)] {
// CHECK:STDOUT:       %Opt.ref.loc9_21: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:       %T.ref.loc9_25: type = name_ref T, %T.loc9_10.2 [symbolic = %T.loc9_10.1 (constants.%T.67d)]
// CHECK:STDOUT:       %Opt.loc9_26.2: type = class_type @Opt, @Opt(constants.%T.67d) [symbolic = %Opt.loc9_26.1 (constants.%Opt.d9a331.1)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %o: @Keep.%Opt.loc9_26.1 (%Opt.d9a331.1) = wrapper_binding o, %o.param
// CHECK:STDOUT:     %return.param: ref @Keep.%Opt.loc9_26.1 (%Opt.d9a331.1) = out_param call_param1
// CHECK:STDOUT:     %return: ref @Keep.%Opt.loc9_26.1 (%Opt.d9a331.1) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Outer.decl: %Outer.type = fn_decl @Outer [concrete = constants.%Outer] {
// CHECK:STDOUT:     %U.patt.loc14_11.1: %pattern_type.9a587c.1 = symbolic_binding_pattern U, 0 [symbolic = %U.patt.loc14_11.2 (constants.%U.patt.3a0)]
// CHECK:STDOUT:     %o.param_patt.loc14_20.1: @Outer.%pattern_type (%pattern_type.b4cad3.2) = value_param_pattern [symbolic = %o.param_patt.loc14_20.2 (constants.%o.param_patt.162f0f.2)]
// CHECK:STDOUT:     %o.patt.loc14_20.1: @Outer.%pattern_type (%pattern_type.b4cad3.2) = wrapper_binding_pattern o, %o.param_patt.loc14_20.1 [symbolic = %o.patt.loc14_20.2 (constants.%o.patt.2892be.2)]
// CHECK:STDOUT:     %return.param_patt.loc14_38.1: @Outer.%pattern_type (%pattern_type.b4cad3.2) = out_param_pattern [symbolic = %return.param_patt.loc14_38.2 (constants.%return.param_patt.640ff8.2)]
// CHECK:STDOUT:     %return.patt.loc14_30.1: @Outer.%pattern_type (%pattern_type.b4cad3.2) = return_slot_pattern %return.param_patt.loc14_38.1, %Opt.loc14_38 [symbolic = %return.patt.loc14_30.2 (constants.%return.patt.931184.2)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Opt.ref.loc14_33: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:     %U.ref.loc14_37: type = name_ref U, %U.loc14_11.2 [symbolic = %U.loc14_11.1 (constants.%U.67d)]
// CHECK:STDOUT:     %Opt.loc14_38: type = class_type @Opt, @Opt(constants.%U.67d) [symbolic = %Opt.loc14_27.1 (constants.%Opt.d9a331.2)]
// CHECK:STDOUT:     %.loc14_38.3: Core.Form = init_form %Opt.loc14_38 [symbolic = %.loc14_38.2 (constants.%.497197.2)]
// CHECK:STDOUT:     %.loc14_13.1: type = splice_block %.loc14_13.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %.loc14_13.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %U.loc14_11.2: type = symbolic_binding U, 0 [symbolic = %U.loc14_11.1 (constants.%U.67d)]
// CHECK:STDOUT:     %o.param: @Outer.%Opt.loc14_27.1 (%Opt.d9a331.2) = value_param call_param0
// CHECK:STDOUT:     %.loc14_27: type = splice_block %Opt.loc14_27.2 [symbolic = %Opt.loc14_27.1 (constants.%Opt.d9a331.2)] {
// CHECK:STDOUT:       %Opt.ref.loc14_22: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:       %U.ref.loc14_26: type = name_ref U, %U.loc14_11.2 [symbolic = %U.loc14_11.1 (constants.%U.67d)]
// CHECK:STDOUT:       %Opt.loc14_27.2: type = class_type @Opt, @Opt(constants.%U.67d) [symbolic = %Opt.loc14_27.1 (constants.%Opt.d9a331.2)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %o: @Outer.%Opt.loc14_27.1 (%Opt.d9a331.2) = wrapper_binding o, %o.param
// CHECK:STDOUT:     %return.param: ref @Outer.%Opt.loc14_27.1 (%Opt.d9a331.2) = out_param call_param1
// CHECK:STDOUT:     %return: ref @Outer.%Opt.loc14_27.1 (%Opt.d9a331.2) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Run.decl: %Run.type = fn_decl @Run [concrete = constants.%Run] {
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
// CHECK:STDOUT: generic fn @Keep(%T.loc9_10.2: type) {
// CHECK:STDOUT:   %T.patt.loc9_10.2: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc9_10.2 (constants.%T.patt.3a0592.1)]
// CHECK:STDOUT:   %T.loc9_10.1: type = symbolic_binding T, 0 [symbolic = %T.loc9_10.1 (constants.%T.67d)]
// CHECK:STDOUT:   %Opt.loc9_26.1: type = class_type @Opt, @Opt(%T.loc9_10.1) [symbolic = %Opt.loc9_26.1 (constants.%Opt.d9a331.1)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Opt.loc9_26.1 [symbolic = %pattern_type (constants.%pattern_type.b4cad3.1)]
// CHECK:STDOUT:   %o.param_patt.loc9_19.2: @Keep.%pattern_type (%pattern_type.b4cad3.1) = value_param_pattern [symbolic = %o.param_patt.loc9_19.2 (constants.%o.param_patt.162f0f.1)]
// CHECK:STDOUT:   %o.patt.loc9_19.2: @Keep.%pattern_type (%pattern_type.b4cad3.1) = wrapper_binding_pattern o, %o.param_patt.loc9_19.2 [symbolic = %o.patt.loc9_19.2 (constants.%o.patt.2892be.1)]
// CHECK:STDOUT:   %.loc9_37.2: Core.Form = init_form %Opt.loc9_26.1 [symbolic = %.loc9_37.2 (constants.%.497197.1)]
// CHECK:STDOUT:   %return.param_patt.loc9_37.2: @Keep.%pattern_type (%pattern_type.b4cad3.1) = out_param_pattern [symbolic = %return.param_patt.loc9_37.2 (constants.%return.param_patt.640ff8.1)]
// CHECK:STDOUT:   %return.patt.loc9_29.2: @Keep.%pattern_type (%pattern_type.b4cad3.1) = return_slot_pattern %return.param_patt.loc9_37.2, %Opt.loc9_26.1 [symbolic = %return.patt.loc9_29.2 (constants.%return.patt.931184.1)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %Opt.loc9_26.1 [symbolic = %require_complete (constants.%require_complete.3e13d3.1)]
// CHECK:STDOUT:   %local.patt.loc10_12.2: @Keep.%pattern_type (%pattern_type.b4cad3.1) = ref_binding_pattern local [symbolic = %local.patt.loc10_12.2 (constants.%local.patt.840b4a.1)]
// CHECK:STDOUT:   %local.var_patt.loc10_3.2: @Keep.%pattern_type (%pattern_type.b4cad3.1) = var_pattern %local.patt.loc10_12.2 [symbolic = %local.var_patt.loc10_3.2 (constants.%local.var_patt.b14276.1)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %Opt.loc9_26.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.9e011f.1)]
// CHECK:STDOUT:   %Copy.facet.loc10_23.3: %Copy.type = facet_value %Opt.loc9_26.1, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet.loc10_23.3 (constants.%Copy.facet.d3dbfc.1)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.loc10_23.3) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.db7d54.1)]
// CHECK:STDOUT:   %.loc10_23.3: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet.loc10_23.3 [symbolic = %.loc10_23.3 (constants.%.c5d36b.1)]
// CHECK:STDOUT:   %impl.elem0.loc10_23.2: @Keep.%.loc10_23.3 (%.c5d36b.1) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc10_23.2 (constants.%impl.elem0.e6cc09.1)]
// CHECK:STDOUT:   %specific_impl_fn.loc10_23.2: <specific function> = specific_impl_function %impl.elem0.loc10_23.2, @Copy.WithSelf.Op.1(%Copy.facet.loc10_23.3) [symbolic = %specific_impl_fn.loc10_23.2 (constants.%specific_impl_fn.94a19a.1)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %Opt.loc9_26.1, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.10a2ef.1)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %Opt.loc9_26.1, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.0358b2.1)]
// CHECK:STDOUT:   %Destroy.facet.loc10_3.3: %Destroy.type = facet_value %Opt.loc9_26.1, (%DestroyImpl.lookup_impl_witness, %SubobjectDestroy.lookup_impl_witness) [symbolic = %Destroy.facet.loc10_3.3 (constants.%Destroy.facet.4cfa51.1)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%o.param: @Keep.%Opt.loc9_26.1 (%Opt.d9a331.1)) -> out %return.param: @Keep.%Opt.loc9_26.1 (%Opt.d9a331.1) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %local.var: ref @Keep.%Opt.loc9_26.1 (%Opt.d9a331.1) = var_storage %local.var_patt.loc10_3.1
// CHECK:STDOUT:     %o.ref: @Keep.%Opt.loc9_26.1 (%Opt.d9a331.1) = name_ref o, %o
// CHECK:STDOUT:     %impl.elem0.loc10_23.1: @Keep.%.loc10_23.3 (%.c5d36b.1) = impl_witness_access constants.%Copy.lookup_impl_witness.9e011f.1, element0 [symbolic = %impl.elem0.loc10_23.2 (constants.%impl.elem0.e6cc09.1)]
// CHECK:STDOUT:     %bound_method.loc10_23.1: <bound method> = bound_method %o.ref, %impl.elem0.loc10_23.1
// CHECK:STDOUT:     %Copy.facet.loc10_23.1: %Copy.type = facet_value constants.%Opt.d9a331.1, (constants.%Copy.lookup_impl_witness.9e011f.1) [symbolic = %Copy.facet.loc10_23.3 (constants.%Copy.facet.d3dbfc.1)]
// CHECK:STDOUT:     %.loc10_23.1: %Copy.type = converted constants.%Opt.d9a331.1, %Copy.facet.loc10_23.1 [symbolic = %Copy.facet.loc10_23.3 (constants.%Copy.facet.d3dbfc.1)]
// CHECK:STDOUT:     %Copy.facet.loc10_23.2: %Copy.type = facet_value constants.%Opt.d9a331.1, (constants.%Copy.lookup_impl_witness.9e011f.1) [symbolic = %Copy.facet.loc10_23.3 (constants.%Copy.facet.d3dbfc.1)]
// CHECK:STDOUT:     %.loc10_23.2: %Copy.type = converted constants.%Opt.d9a331.1, %Copy.facet.loc10_23.2 [symbolic = %Copy.facet.loc10_23.3 (constants.%Copy.facet.d3dbfc.1)]
// CHECK:STDOUT:     %specific_impl_fn.loc10_23.1: <specific function> = specific_impl_function %impl.elem0.loc10_23.1, @Copy.WithSelf.Op.1(constants.%Copy.facet.d3dbfc.1) [symbolic = %specific_impl_fn.loc10_23.2 (constants.%specific_impl_fn.94a19a.1)]
// CHECK:STDOUT:     %bound_method.loc10_23.2: <bound method> = bound_method %o.ref, %specific_impl_fn.loc10_23.1
// CHECK:STDOUT:     %.loc10_3.1: ref @Keep.%Opt.loc9_26.1 (%Opt.d9a331.1) = splice_block %local.var {}
// CHECK:STDOUT:     %Copy.WithSelf.Op.call.loc10: init @Keep.%Opt.loc9_26.1 (%Opt.d9a331.1) to %.loc10_3.1 = call %bound_method.loc10_23.2(%o.ref)
// CHECK:STDOUT:     assign %local.var, %Copy.WithSelf.Op.call.loc10
// CHECK:STDOUT:     %.loc10_19: type = splice_block %Opt.loc10 [symbolic = %Opt.loc9_26.1 (constants.%Opt.d9a331.1)] {
// CHECK:STDOUT:       %Opt.ref.loc10: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:       %T.ref.loc10: type = name_ref T, %T.loc9_10.2 [symbolic = %T.loc9_10.1 (constants.%T.67d)]
// CHECK:STDOUT:       %Opt.loc10: type = class_type @Opt, @Opt(constants.%T.67d) [symbolic = %Opt.loc9_26.1 (constants.%Opt.d9a331.1)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %local: ref @Keep.%Opt.loc9_26.1 (%Opt.d9a331.1) = wrapper_binding local, %local.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %local.patt.loc10_12.1: @Keep.%pattern_type (%pattern_type.b4cad3.1) = ref_binding_pattern local [symbolic = %local.patt.loc10_12.2 (constants.%local.patt.840b4a.1)]
// CHECK:STDOUT:       %local.var_patt.loc10_3.1: @Keep.%pattern_type (%pattern_type.b4cad3.1) = var_pattern %local.patt.loc10_12.1 [symbolic = %local.var_patt.loc10_3.2 (constants.%local.var_patt.b14276.1)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %local.ref: ref @Keep.%Opt.loc9_26.1 (%Opt.d9a331.1) = name_ref local, %local
// CHECK:STDOUT:     %.loc11_10.1: @Keep.%Opt.loc9_26.1 (%Opt.d9a331.1) = acquire_value %local.ref
// CHECK:STDOUT:     %impl.elem0.loc11: @Keep.%.loc10_23.3 (%.c5d36b.1) = impl_witness_access constants.%Copy.lookup_impl_witness.9e011f.1, element0 [symbolic = %impl.elem0.loc10_23.2 (constants.%impl.elem0.e6cc09.1)]
// CHECK:STDOUT:     %bound_method.loc11_10.1: <bound method> = bound_method %.loc11_10.1, %impl.elem0.loc11
// CHECK:STDOUT:     %Copy.facet.loc11_10.1: %Copy.type = facet_value constants.%Opt.d9a331.1, (constants.%Copy.lookup_impl_witness.9e011f.1) [symbolic = %Copy.facet.loc10_23.3 (constants.%Copy.facet.d3dbfc.1)]
// CHECK:STDOUT:     %.loc11_10.2: %Copy.type = converted constants.%Opt.d9a331.1, %Copy.facet.loc11_10.1 [symbolic = %Copy.facet.loc10_23.3 (constants.%Copy.facet.d3dbfc.1)]
// CHECK:STDOUT:     %Copy.facet.loc11_10.2: %Copy.type = facet_value constants.%Opt.d9a331.1, (constants.%Copy.lookup_impl_witness.9e011f.1) [symbolic = %Copy.facet.loc10_23.3 (constants.%Copy.facet.d3dbfc.1)]
// CHECK:STDOUT:     %.loc11_10.3: %Copy.type = converted constants.%Opt.d9a331.1, %Copy.facet.loc11_10.2 [symbolic = %Copy.facet.loc10_23.3 (constants.%Copy.facet.d3dbfc.1)]
// CHECK:STDOUT:     %specific_impl_fn.loc11: <specific function> = specific_impl_function %impl.elem0.loc11, @Copy.WithSelf.Op.1(constants.%Copy.facet.d3dbfc.1) [symbolic = %specific_impl_fn.loc10_23.2 (constants.%specific_impl_fn.94a19a.1)]
// CHECK:STDOUT:     %bound_method.loc11_10.2: <bound method> = bound_method %.loc11_10.1, %specific_impl_fn.loc11
// CHECK:STDOUT:     %.loc9_37.1: ref @Keep.%Opt.loc9_26.1 (%Opt.d9a331.1) = splice_block %return.param {}
// CHECK:STDOUT:     %Copy.WithSelf.Op.call.loc11: init @Keep.%Opt.loc9_26.1 (%Opt.d9a331.1) to %.loc9_37.1 = call %bound_method.loc11_10.2(%.loc11_10.1)
// CHECK:STDOUT:     %Destroy.facet.loc10_3.1: %Destroy.type = facet_value constants.%Opt.d9a331.1, (constants.%DestroyImpl.lookup_impl_witness.10a2ef.1, constants.%SubobjectDestroy.lookup_impl_witness.0358b2.1) [symbolic = %Destroy.facet.loc10_3.3 (constants.%Destroy.facet.4cfa51.1)]
// CHECK:STDOUT:     %.loc10_3.2: %Destroy.type = converted constants.%Opt.d9a331.1, %Destroy.facet.loc10_3.1 [symbolic = %Destroy.facet.loc10_3.3 (constants.%Destroy.facet.4cfa51.1)]
// CHECK:STDOUT:     %Destroy.facet.loc10_3.2: %Destroy.type = facet_value constants.%Opt.d9a331.1, (constants.%DestroyImpl.lookup_impl_witness.10a2ef.1, constants.%SubobjectDestroy.lookup_impl_witness.0358b2.1) [symbolic = %Destroy.facet.loc10_3.3 (constants.%Destroy.facet.4cfa51.1)]
// CHECK:STDOUT:     %.loc10_3.3: %Destroy.type = converted constants.%Opt.d9a331.1, %Destroy.facet.loc10_3.2 [symbolic = %Destroy.facet.loc10_3.3 (constants.%Destroy.facet.4cfa51.1)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%local.var)
// CHECK:STDOUT:     return %Copy.WithSelf.Op.call.loc11 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Outer(%U.loc14_11.2: type) {
// CHECK:STDOUT:   %U.patt.loc14_11.2: %pattern_type.9a587c.1 = symbolic_binding_pattern U, 0 [symbolic = %U.patt.loc14_11.2 (constants.%U.patt.3a0)]
// CHECK:STDOUT:   %U.loc14_11.1: type = symbolic_binding U, 0 [symbolic = %U.loc14_11.1 (constants.%U.67d)]
// CHECK:STDOUT:   %Opt.loc14_27.1: type = class_type @Opt, @Opt(%U.loc14_11.1) [symbolic = %Opt.loc14_27.1 (constants.%Opt.d9a331.2)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Opt.loc14_27.1 [symbolic = %pattern_type (constants.%pattern_type.b4cad3.2)]
// CHECK:STDOUT:   %o.param_patt.loc14_20.2: @Outer.%pattern_type (%pattern_type.b4cad3.2) = value_param_pattern [symbolic = %o.param_patt.loc14_20.2 (constants.%o.param_patt.162f0f.2)]
// CHECK:STDOUT:   %o.patt.loc14_20.2: @Outer.%pattern_type (%pattern_type.b4cad3.2) = wrapper_binding_pattern o, %o.param_patt.loc14_20.2 [symbolic = %o.patt.loc14_20.2 (constants.%o.patt.2892be.2)]
// CHECK:STDOUT:   %.loc14_38.2: Core.Form = init_form %Opt.loc14_27.1 [symbolic = %.loc14_38.2 (constants.%.497197.2)]
// CHECK:STDOUT:   %return.param_patt.loc14_38.2: @Outer.%pattern_type (%pattern_type.b4cad3.2) = out_param_pattern [symbolic = %return.param_patt.loc14_38.2 (constants.%return.param_patt.640ff8.2)]
// CHECK:STDOUT:   %return.patt.loc14_30.2: @Outer.%pattern_type (%pattern_type.b4cad3.2) = return_slot_pattern %return.param_patt.loc14_38.2, %Opt.loc14_27.1 [symbolic = %return.patt.loc14_30.2 (constants.%return.patt.931184.2)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %Opt.loc14_27.1 [symbolic = %require_complete (constants.%require_complete.3e13d3.2)]
// CHECK:STDOUT:   %Keep.specific_fn.loc15_10.2: <specific function> = specific_function constants.%Keep, @Keep(%U.loc14_11.1) [symbolic = %Keep.specific_fn.loc15_10.2 (constants.%Keep.specific_fn.bd6)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%o.param: @Outer.%Opt.loc14_27.1 (%Opt.d9a331.2)) -> out %return.param: @Outer.%Opt.loc14_27.1 (%Opt.d9a331.2) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %Keep.ref: %Keep.type = name_ref Keep, file.%Keep.decl [concrete = constants.%Keep]
// CHECK:STDOUT:     %o.ref: @Outer.%Opt.loc14_27.1 (%Opt.d9a331.2) = name_ref o, %o
// CHECK:STDOUT:     %Keep.specific_fn.loc15_10.1: <specific function> = specific_function %Keep.ref, @Keep(constants.%U.67d) [symbolic = %Keep.specific_fn.loc15_10.2 (constants.%Keep.specific_fn.bd6)]
// CHECK:STDOUT:     %.loc14_38.1: ref @Outer.%Opt.loc14_27.1 (%Opt.d9a331.2) = splice_block %return.param {}
// CHECK:STDOUT:     %Keep.call: init @Outer.%Opt.loc14_27.1 (%Opt.d9a331.2) to %.loc14_38.1 = call %Keep.specific_fn.loc15_10.1(%o.ref)
// CHECK:STDOUT:     return %Keep.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Run() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.var: ref %Opt.90b = var_storage %a.var_patt
// CHECK:STDOUT:   %Outer.ref: %Outer.type = name_ref Outer, file.%Outer.decl [concrete = constants.%Outer]
// CHECK:STDOUT:   %Opt.ref.loc19_27: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:   %i32.loc19_31: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Opt.loc19_34: type = class_type @Opt, @Opt(constants.%i32) [concrete = constants.%Opt.90b]
// CHECK:STDOUT:   %.loc19_35: %Opt.Some.type.e3a = specific_constant generated.%Opt.Some.decl, @Opt(constants.%i32) [concrete = constants.%Opt.Some.f1e]
// CHECK:STDOUT:   %Some.ref: %Opt.Some.type.e3a = name_ref Some, %.loc19_35 [concrete = constants.%Opt.Some.f1e]
// CHECK:STDOUT:   %int_7.loc19: Core.IntLiteral = int_value 7 [concrete = constants.%int_7.29f]
// CHECK:STDOUT:   %Opt.Some.specific_fn: <specific function> = specific_function %Some.ref, @Opt.Some(constants.%i32) [concrete = constants.%Opt.Some.specific_fn]
// CHECK:STDOUT:   %.loc19_42.1: ref %Opt.90b = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc19: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc19_41.1: <bound method> = bound_method %int_7.loc19, %impl.elem0.loc19 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5f1]
// CHECK:STDOUT:   %specific_fn.loc19: <specific function> = specific_function %impl.elem0.loc19, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc19_41.2: <bound method> = bound_method %int_7.loc19, %specific_fn.loc19 [concrete = constants.%bound_method.a5e]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19: init %i32 = call %bound_method.loc19_41.2(%int_7.loc19) [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc19_41.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc19_41.2: %i32 = converted %int_7.loc19, %.loc19_41.1 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %Opt.Some.call: init %Opt.90b to %.loc19_42.1 = call %Opt.Some.specific_fn(%.loc19_41.2)
// CHECK:STDOUT:   %Outer.specific_fn: <specific function> = specific_function %Outer.ref, @Outer(constants.%i32) [concrete = constants.%Outer.specific_fn]
// CHECK:STDOUT:   %.loc19_3.1: ref %Opt.90b = splice_block %a.var {}
// CHECK:STDOUT:   %.loc19_42.2: ref %Opt.90b = temporary %.loc19_42.1, %Opt.Some.call
// CHECK:STDOUT:   %.loc19_42.3: %Opt.90b = acquire_value %.loc19_42.2
// CHECK:STDOUT:   %Outer.call: init %Opt.90b to %.loc19_3.1 = call %Outer.specific_fn(%.loc19_42.3)
// CHECK:STDOUT:   assign %a.var, %Outer.call
// CHECK:STDOUT:   %.loc19_17: type = splice_block %Opt.loc19_17 [concrete = constants.%Opt.90b] {
// CHECK:STDOUT:     %Opt.ref.loc19_10: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:     %i32.loc19_14: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %Opt.loc19_17: type = class_type @Opt, @Opt(constants.%i32) [concrete = constants.%Opt.90b]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %a: ref %Opt.90b = wrapper_binding a, %a.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %a.patt: %pattern_type.52f = ref_binding_pattern a [concrete = constants.%a.patt.853]
// CHECK:STDOUT:     %a.var_patt: %pattern_type.52f = var_pattern %a.patt [concrete = constants.%a.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %a.ref: ref %Opt.90b = name_ref a, %a
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %v.patt: %pattern_type.d94 = value_binding_pattern v [concrete = constants.%v.patt]
// CHECK:STDOUT:     %.loc21_17: %pattern_type.6e0 = tuple_pattern (%v.patt) [concrete = constants.%.d4d]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc21_24.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc21_24.1: <bound method> = bound_method %int_0, %impl.elem0.loc21_24.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.837]
// CHECK:STDOUT:   %specific_fn.loc21_24.1: <specific function> = specific_function %impl.elem0.loc21_24.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc21_24.2: <bound method> = bound_method %int_0, %specific_fn.loc21_24.1 [concrete = constants.%bound_method.ff6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21_24: init %u1 = call %bound_method.loc21_24.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc21_24.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21_24 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc21_24.2: %u1 = converted %int_0, %.loc21_24.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc21_24.3: ref %u1 = class_element_access %a.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc21_24.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc21_24.3: <bound method> = bound_method %.loc21_24.2, %impl.elem0.loc21_24.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.916]
// CHECK:STDOUT:   %specific_fn.loc21_24.2: <specific function> = specific_function %impl.elem0.loc21_24.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc21_24.4: <bound method> = bound_method %.loc21_24.2, %specific_fn.loc21_24.2 [concrete = constants.%bound_method.cee]
// CHECK:STDOUT:   %.loc21_24.4: %u1 = acquire_value %.loc21_24.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc21: init bool = call %bound_method.loc21_24.4(%.loc21_24.2, %.loc21_24.4)
// CHECK:STDOUT:   %.loc21_24.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc21
// CHECK:STDOUT:   %.loc21_24.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc21, %.loc21_24.5
// CHECK:STDOUT:   if %.loc21_24.6 br !match.case.then.loc21 else br !match.case.else.loc21
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc21:
// CHECK:STDOUT:   %.loc21_24.7: ref %.ece = class_element_access %a.ref, element1
// CHECK:STDOUT:   %.loc21_24.8: ref %tuple.type.294 = class_element_access %.loc21_24.7, element0
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %.loc21_24.8, element0
// CHECK:STDOUT:   %.loc21_24.9: %i32 = acquire_value %tuple.elem0
// CHECK:STDOUT:   %i32.loc21: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %v: %i32 = wrapper_binding v, %.loc21_24.9
// CHECK:STDOUT:   %v.ref: %i32 = name_ref v, %v
// CHECK:STDOUT:   %int_7.loc21: Core.IntLiteral = int_value 7 [concrete = constants.%int_7.29f]
// CHECK:STDOUT:   %impl.elem1: %.e31 = impl_witness_access constants.%SubWith.impl_witness.79f, element1 [concrete = constants.%Int.as.SubWith.impl.Op.d37a9a.2]
// CHECK:STDOUT:   %bound_method.loc21_38.1: <bound method> = bound_method %v.ref, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc21_38: <specific function> = specific_function %impl.elem1, @Int.as.SubWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.SubWith.impl.Op.specific_fn.4024ef.1]
// CHECK:STDOUT:   %bound_method.loc21_38.2: <bound method> = bound_method %v.ref, %specific_fn.loc21_38
// CHECK:STDOUT:   %.loc21_38: %Int.as.SubWith.impl.Op.type.68921c.1 = specific_constant imports.%Core.Op.eb5, @Int.as.SubWith.impl.c31(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.SubWith.impl.Op.d37a9a.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.SubWith.impl.Op.type.68921c.1 = name_ref Op, %.loc21_38 [concrete = constants.%Int.as.SubWith.impl.Op.d37a9a.1]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.bound: <bound method> = bound_method %v.ref, %Op.ref
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.SubWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.fc6) [concrete = constants.%Int.as.SubWith.impl.Op.specific_fn.4024ef.2]
// CHECK:STDOUT:   %bound_method.loc21_38.3: <bound method> = bound_method %v.ref, %Int.as.SubWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc21_40: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc21_40.1: <bound method> = bound_method %int_7.loc21, %impl.elem0.loc21_40 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.5f1]
// CHECK:STDOUT:   %specific_fn.loc21_40: <specific function> = specific_function %impl.elem0.loc21_40, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc21_40.2: <bound method> = bound_method %int_7.loc21, %specific_fn.loc21_40 [concrete = constants.%bound_method.a5e]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21_40: init %i32 = call %bound_method.loc21_40.2(%int_7.loc21) [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc21_40.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21_40 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc21_40.2: %i32 = converted %int_7.loc21, %.loc21_40.1 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.call: init %i32 = call %bound_method.loc21_38.3(%v.ref, %.loc21_40.2)
// CHECK:STDOUT:   %Destroy.facet.loc19_42.1: %Destroy.type = facet_value constants.%Opt.90b, (constants.%DestroyImpl.impl_witness.f72, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.d90]
// CHECK:STDOUT:   %.loc19_42.4: %Destroy.type = converted constants.%Opt.90b, %Destroy.facet.loc19_42.1 [concrete = constants.%Destroy.facet.d90]
// CHECK:STDOUT:   %Destroy.facet.loc19_42.2: %Destroy.type = facet_value constants.%Opt.90b, (constants.%DestroyImpl.impl_witness.f72, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.d90]
// CHECK:STDOUT:   %.loc19_42.5: %Destroy.type = converted constants.%Opt.90b, %Destroy.facet.loc19_42.2 [concrete = constants.%Destroy.facet.d90]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc19_42.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc19_42.2)
// CHECK:STDOUT:   %Destroy.facet.loc19_3.1: %Destroy.type = facet_value constants.%Opt.90b, (constants.%DestroyImpl.impl_witness.f72, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.d90]
// CHECK:STDOUT:   %.loc19_3.2: %Destroy.type = converted constants.%Opt.90b, %Destroy.facet.loc19_3.1 [concrete = constants.%Destroy.facet.d90]
// CHECK:STDOUT:   %Destroy.facet.loc19_3.2: %Destroy.type = facet_value constants.%Opt.90b, (constants.%DestroyImpl.impl_witness.f72, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.d90]
// CHECK:STDOUT:   %.loc19_3.3: %Destroy.type = converted constants.%Opt.90b, %Destroy.facet.loc19_3.2 [concrete = constants.%Destroy.facet.d90]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc19_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%a.var)
// CHECK:STDOUT:   return %Int.as.SubWith.impl.Op.call
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc21:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.52f = expr_pattern %None.ref in [concrete] {
// CHECK:STDOUT:       %.loc22_10.2: %Opt.90b = specific_constant @Opt.%None, @Opt(constants.%i32) [concrete = constants.%Opt.val.306]
// CHECK:STDOUT:       %None.ref: %Opt.90b = name_ref None, %.loc22_10.2 [concrete = constants.%Opt.val.306]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc22_10.1: %Opt.90b = splice_block %None.ref [concrete = constants.%Opt.val.306] {
// CHECK:STDOUT:     %.loc22_10.2: %Opt.90b = specific_constant @Opt.%None, @Opt(constants.%i32) [concrete = constants.%Opt.val.306]
// CHECK:STDOUT:     %None.ref: %Opt.90b = name_ref None, %.loc22_10.2 [concrete = constants.%Opt.val.306]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_1.loc22_16: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc22_16.1: %.c58 = impl_witness_access constants.%ImplicitAs.impl_witness.51b, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.470]
// CHECK:STDOUT:   %bound_method.loc22_16.1: <bound method> = bound_method %int_1.loc22_16, %impl.elem0.loc22_16.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.143]
// CHECK:STDOUT:   %specific_fn.loc22_16.1: <specific function> = specific_function %impl.elem0.loc22_16.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.3d3]
// CHECK:STDOUT:   %bound_method.loc22_16.2: <bound method> = bound_method %int_1.loc22_16, %specific_fn.loc22_16.1 [concrete = constants.%bound_method.47f]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22_16: init %u1 = call %bound_method.loc22_16.2(%int_1.loc22_16) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc22_16.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22_16 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc22_16.2: %u1 = converted %int_1.loc22_16, %.loc22_16.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc22_16.3: ref %u1 = class_element_access %a.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc22_16.2: %.cc4 = impl_witness_access constants.%EqWith.impl_witness.975, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.d82]
// CHECK:STDOUT:   %bound_method.loc22_16.3: <bound method> = bound_method %.loc22_16.2, %impl.elem0.loc22_16.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.b10]
// CHECK:STDOUT:   %specific_fn.loc22_16.2: <specific function> = specific_function %impl.elem0.loc22_16.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.3ce]
// CHECK:STDOUT:   %bound_method.loc22_16.4: <bound method> = bound_method %.loc22_16.2, %specific_fn.loc22_16.2 [concrete = constants.%bound_method.87c]
// CHECK:STDOUT:   %.loc22_16.4: %u1 = acquire_value %.loc22_16.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc22: init bool = call %bound_method.loc22_16.4(%.loc22_16.2, %.loc22_16.4)
// CHECK:STDOUT:   %.loc22_16.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc22
// CHECK:STDOUT:   %.loc22_16.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc22, %.loc22_16.5
// CHECK:STDOUT:   if %.loc22_16.6 br !match.case.then.loc22 else br !match.case.else.loc22
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc22:
// CHECK:STDOUT:   %int_1.loc22_28: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc22_29: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc22_29.1: <bound method> = bound_method %int_1.loc22_28, %impl.elem0.loc22_29 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282]
// CHECK:STDOUT:   %specific_fn.loc22_29: <specific function> = specific_function %impl.elem0.loc22_29, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc22_29.2: <bound method> = bound_method %int_1.loc22_28, %specific_fn.loc22_29 [concrete = constants.%bound_method.3bd]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22_29: init %i32 = call %bound_method.loc22_29.2(%int_1.loc22_28) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc22_29: init %i32 = converted %int_1.loc22_28, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22_29 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Destroy.facet.loc19_42.3: %Destroy.type = facet_value constants.%Opt.90b, (constants.%DestroyImpl.impl_witness.f72, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.d90]
// CHECK:STDOUT:   %.loc19_42.6: %Destroy.type = converted constants.%Opt.90b, %Destroy.facet.loc19_42.3 [concrete = constants.%Destroy.facet.d90]
// CHECK:STDOUT:   %Destroy.facet.loc19_42.4: %Destroy.type = facet_value constants.%Opt.90b, (constants.%DestroyImpl.impl_witness.f72, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.d90]
// CHECK:STDOUT:   %.loc19_42.7: %Destroy.type = converted constants.%Opt.90b, %Destroy.facet.loc19_42.4 [concrete = constants.%Destroy.facet.d90]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc19_42.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.3(%.loc19_42.2)
// CHECK:STDOUT:   %Destroy.facet.loc19_3.3: %Destroy.type = facet_value constants.%Opt.90b, (constants.%DestroyImpl.impl_witness.f72, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.d90]
// CHECK:STDOUT:   %.loc19_3.4: %Destroy.type = converted constants.%Opt.90b, %Destroy.facet.loc19_3.3 [concrete = constants.%Destroy.facet.d90]
// CHECK:STDOUT:   %Destroy.facet.loc19_3.4: %Destroy.type = facet_value constants.%Opt.90b, (constants.%DestroyImpl.impl_witness.f72, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.d90]
// CHECK:STDOUT:   %.loc19_3.5: %Destroy.type = converted constants.%Opt.90b, %Destroy.facet.loc19_3.4 [concrete = constants.%Destroy.facet.d90]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc19_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.4(%a.var)
// CHECK:STDOUT:   return %.loc22_29
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc22:
// CHECK:STDOUT:   br !match.done
// CHECK:STDOUT:
// CHECK:STDOUT: !match.done:
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %impl.elem0.loc24: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc24_11.1: <bound method> = bound_method %int_2, %impl.elem0.loc24 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8a6]
// CHECK:STDOUT:   %specific_fn.loc24: <specific function> = specific_function %impl.elem0.loc24, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc24_11.2: <bound method> = bound_method %int_2, %specific_fn.loc24 [concrete = constants.%bound_method.a55]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc24: init %i32 = call %bound_method.loc24_11.2(%int_2) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc24: init %i32 = converted %int_2, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc24 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %Destroy.facet.loc19_42.5: %Destroy.type = facet_value constants.%Opt.90b, (constants.%DestroyImpl.impl_witness.f72, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.d90]
// CHECK:STDOUT:   %.loc19_42.8: %Destroy.type = converted constants.%Opt.90b, %Destroy.facet.loc19_42.5 [concrete = constants.%Destroy.facet.d90]
// CHECK:STDOUT:   %Destroy.facet.loc19_42.6: %Destroy.type = facet_value constants.%Opt.90b, (constants.%DestroyImpl.impl_witness.f72, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.d90]
// CHECK:STDOUT:   %.loc19_42.9: %Destroy.type = converted constants.%Opt.90b, %Destroy.facet.loc19_42.6 [concrete = constants.%Destroy.facet.d90]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc19_42.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.5(%.loc19_42.2)
// CHECK:STDOUT:   %Destroy.facet.loc19_3.5: %Destroy.type = facet_value constants.%Opt.90b, (constants.%DestroyImpl.impl_witness.f72, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.d90]
// CHECK:STDOUT:   %.loc19_3.6: %Destroy.type = converted constants.%Opt.90b, %Destroy.facet.loc19_3.5 [concrete = constants.%Destroy.facet.d90]
// CHECK:STDOUT:   %Destroy.facet.loc19_3.6: %Destroy.type = facet_value constants.%Opt.90b, (constants.%DestroyImpl.impl_witness.f72, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.d90]
// CHECK:STDOUT:   %.loc19_3.7: %Destroy.type = converted constants.%Opt.90b, %Destroy.facet.loc19_3.6 [concrete = constants.%Destroy.facet.d90]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc19_3.3: init %empty_tuple.type = call %SelfDestruct.specific_fn.6(%a.var)
// CHECK:STDOUT:   return %.loc24
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_42.1(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_42.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_42.3(%self.param: ref %tuple.type.294) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc19_42.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc19_42.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc19_42.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc19_42.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc19_42.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc19_42.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_42.4(%self.param: ref %.ece) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_42.5(%self.param: ref %struct_type.discriminant.payload.023) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc19_42.1: ref %.ece = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc19_42.1: %Destroy.type = facet_value constants.%.ece, (constants.%DestroyImpl.impl_witness.271, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.586]
// CHECK:STDOUT:   %.loc19_42.2: %Destroy.type = converted constants.%.ece, %Destroy.facet.loc19_42.1 [concrete = constants.%Destroy.facet.586]
// CHECK:STDOUT:   %Destroy.facet.loc19_42.2: %Destroy.type = facet_value constants.%.ece, (constants.%DestroyImpl.impl_witness.271, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.586]
// CHECK:STDOUT:   %.loc19_42.3: %Destroy.type = converted constants.%.ece, %Destroy.facet.loc19_42.2 [concrete = constants.%Destroy.facet.586]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc19_42.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc19_42.1)
// CHECK:STDOUT:   %.loc19_42.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc19_42.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc19_42.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc19_42.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc19_42.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc19_42.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc19_42.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc19_42.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc19_42.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_42.6(%self.param: ref %Opt.90b) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Keep(constants.%T.67d) {
// CHECK:STDOUT:   %T.patt.loc9_10.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc9_10.1 => constants.%T.67d
// CHECK:STDOUT:   %Opt.loc9_26.1 => constants.%Opt.d9a331.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.b4cad3.1
// CHECK:STDOUT:   %o.param_patt.loc9_19.2 => constants.%o.param_patt.162f0f.1
// CHECK:STDOUT:   %o.patt.loc9_19.2 => constants.%o.patt.2892be.1
// CHECK:STDOUT:   %.loc9_37.2 => constants.%.497197.1
// CHECK:STDOUT:   %return.param_patt.loc9_37.2 => constants.%return.param_patt.640ff8.1
// CHECK:STDOUT:   %return.patt.loc9_29.2 => constants.%return.patt.931184.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Outer(constants.%U.67d) {
// CHECK:STDOUT:   %U.patt.loc14_11.2 => constants.%U.patt.3a0
// CHECK:STDOUT:   %U.loc14_11.1 => constants.%U.67d
// CHECK:STDOUT:   %Opt.loc14_27.1 => constants.%Opt.d9a331.2
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.b4cad3.2
// CHECK:STDOUT:   %o.param_patt.loc14_20.2 => constants.%o.param_patt.162f0f.2
// CHECK:STDOUT:   %o.patt.loc14_20.2 => constants.%o.patt.2892be.2
// CHECK:STDOUT:   %.loc14_38.2 => constants.%.497197.2
// CHECK:STDOUT:   %return.param_patt.loc14_38.2 => constants.%return.param_patt.640ff8.2
// CHECK:STDOUT:   %return.patt.loc14_30.2 => constants.%return.patt.931184.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Keep(constants.%U.67d) {
// CHECK:STDOUT:   %T.patt.loc9_10.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc9_10.1 => constants.%U.67d
// CHECK:STDOUT:   %Opt.loc9_26.1 => constants.%Opt.d9a331.2
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.b4cad3.2
// CHECK:STDOUT:   %o.param_patt.loc9_19.2 => constants.%o.param_patt.162f0f.2
// CHECK:STDOUT:   %o.patt.loc9_19.2 => constants.%o.patt.2892be.2
// CHECK:STDOUT:   %.loc9_37.2 => constants.%.497197.2
// CHECK:STDOUT:   %return.param_patt.loc9_37.2 => constants.%return.param_patt.640ff8.2
// CHECK:STDOUT:   %return.patt.loc9_29.2 => constants.%return.patt.931184.2
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%require_complete.3e13d3.2
// CHECK:STDOUT:   %local.patt.loc10_12.2 => constants.%local.patt.840b4a.2
// CHECK:STDOUT:   %local.var_patt.loc10_3.2 => constants.%local.var_patt.b14276.2
// CHECK:STDOUT:   %Copy.lookup_impl_witness => constants.%Copy.lookup_impl_witness.9e011f.2
// CHECK:STDOUT:   %Copy.facet.loc10_23.3 => constants.%Copy.facet.d3dbfc.2
// CHECK:STDOUT:   %Copy.WithSelf.Op.type => constants.%Copy.WithSelf.Op.type.db7d54.2
// CHECK:STDOUT:   %.loc10_23.3 => constants.%.c5d36b.2
// CHECK:STDOUT:   %impl.elem0.loc10_23.2 => constants.%impl.elem0.e6cc09.2
// CHECK:STDOUT:   %specific_impl_fn.loc10_23.2 => constants.%specific_impl_fn.94a19a.2
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness => constants.%DestroyImpl.lookup_impl_witness.10a2ef.2
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness => constants.%SubobjectDestroy.lookup_impl_witness.0358b2.2
// CHECK:STDOUT:   %Destroy.facet.loc10_3.3 => constants.%Destroy.facet.4cfa51.2
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.11cb13.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Outer(constants.%i32) {
// CHECK:STDOUT:   %U.patt.loc14_11.2 => constants.%U.patt.3a0
// CHECK:STDOUT:   %U.loc14_11.1 => constants.%i32
// CHECK:STDOUT:   %Opt.loc14_27.1 => constants.%Opt.90b
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.52f
// CHECK:STDOUT:   %o.param_patt.loc14_20.2 => constants.%o.param_patt.491
// CHECK:STDOUT:   %o.patt.loc14_20.2 => constants.%o.patt.067
// CHECK:STDOUT:   %.loc14_38.2 => constants.%.26f
// CHECK:STDOUT:   %return.param_patt.loc14_38.2 => constants.%return.param_patt.b9f
// CHECK:STDOUT:   %return.patt.loc14_30.2 => constants.%return.patt.d30
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.fa8
// CHECK:STDOUT:   %Keep.specific_fn.loc15_10.2 => constants.%Keep.specific_fn.e91
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Keep(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc9_10.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc9_10.1 => constants.%i32
// CHECK:STDOUT:   %Opt.loc9_26.1 => constants.%Opt.90b
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.52f
// CHECK:STDOUT:   %o.param_patt.loc9_19.2 => constants.%o.param_patt.491
// CHECK:STDOUT:   %o.patt.loc9_19.2 => constants.%o.patt.067
// CHECK:STDOUT:   %.loc9_37.2 => constants.%.26f
// CHECK:STDOUT:   %return.param_patt.loc9_37.2 => constants.%return.param_patt.b9f
// CHECK:STDOUT:   %return.patt.loc9_29.2 => constants.%return.patt.d30
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.fa8
// CHECK:STDOUT:   %local.patt.loc10_12.2 => constants.%local.patt.254
// CHECK:STDOUT:   %local.var_patt.loc10_3.2 => constants.%local.var_patt.fc6
// CHECK:STDOUT:   %Copy.lookup_impl_witness => constants.%custom_witness.bab
// CHECK:STDOUT:   %Copy.facet.loc10_23.3 => constants.%Copy.facet.329
// CHECK:STDOUT:   %Copy.WithSelf.Op.type => constants.%Copy.WithSelf.Op.type.84b
// CHECK:STDOUT:   %.loc10_23.3 => constants.%.9a2
// CHECK:STDOUT:   %impl.elem0.loc10_23.2 => constants.%Copy.WithSelf.Op.416
// CHECK:STDOUT:   %specific_impl_fn.loc10_23.2 => constants.%Copy.WithSelf.Op.416
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness => constants.%DestroyImpl.impl_witness.f72
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness => constants.%custom_witness.b80ef6.6
// CHECK:STDOUT:   %Destroy.facet.loc10_3.3 => constants.%Destroy.facet.d90
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.f46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- adapter_payload.carbon = $adapter_payload
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %A: type = class_type @A [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.20b: <witness> = impl_witness @A.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %Opt.type: type = parameterized_class_name_type @Opt [concrete]
// CHECK:STDOUT:   %Opt.generic: %Opt.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %Keep.type: type = fn_type @Keep [concrete]
// CHECK:STDOUT:   %Keep: %Keep.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %Opt.37a: type = class_type @Opt, @Opt(%A) [concrete]
// CHECK:STDOUT:   %.c81: Core.Form = init_form %Opt.37a [concrete]
// CHECK:STDOUT:   %pattern_type.090: type = pattern_type %Opt.37a [concrete]
// CHECK:STDOUT:   %return.param_patt.033: %pattern_type.090 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.752: %pattern_type.090 = return_slot_pattern %return.param_patt.033, %Opt.37a [concrete]
// CHECK:STDOUT:   %Concrete.type: type = fn_type @Concrete [concrete]
// CHECK:STDOUT:   %Concrete: %Concrete.type = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.571: type = tuple_type (%A) [concrete]
// CHECK:STDOUT:   %.9ee: type = custom_layout_type {size=4, align=4, .Some@0: %tuple.type.571} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.649: type = struct_type {.discriminant: %u1, .payload: %.9ee} [concrete]
// CHECK:STDOUT:   %uninit.1c6: %.9ee = uninitialized_value [concrete]
// CHECK:STDOUT:   %Opt.val.498: %Opt.37a = struct_value (%int_1.5c2, %uninit.1c6) [concrete]
// CHECK:STDOUT:   %c.patt: %pattern_type.090 = ref_binding_pattern c [concrete]
// CHECK:STDOUT:   %c.var_patt: %pattern_type.090 = var_pattern %c.patt [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7f5: type = fn_type @Copy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.416: %Copy.WithSelf.Op.type.7f5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.bab: <witness> = custom_witness (%Copy.WithSelf.Op.416), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.ffb: %Copy.type = facet_value %Opt.37a, (%custom_witness.bab) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.8a4: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.ffb) [concrete]
// CHECK:STDOUT:   %.7b5: type = fn_type_with_self_type %Copy.WithSelf.Op.type.8a4, %Copy.facet.ffb [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.bound: <bound method> = bound_method %Opt.val.498, %Copy.WithSelf.Op.416 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc22_3.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc22_3.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Destroy.facet.96c: %Destroy.type = facet_value %A, (%DestroyImpl.impl_witness.20b, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.5: type = fn_type @SubobjectDestroy.WithSelf.Op.loc22_3.5 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.5: %SubobjectDestroy.WithSelf.Op.type.6870fd.5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.5: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.5), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.bc1: %SubobjectDestroy.type = facet_value %.9ee, (%custom_witness.b80ef6.5) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.3c3: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.bc1) [concrete]
// CHECK:STDOUT:   %Destroy.facet.7d1: %Destroy.type = facet_value %.9ee, (%DestroyImpl.impl_witness.3c3, %custom_witness.b80ef6.5) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b66: %SubobjectDestroy.type = facet_value %u1, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b66) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e08: %Destroy.type = facet_value %u1, (%DestroyImpl.impl_witness.1e5, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.7: type = fn_type @SubobjectDestroy.WithSelf.Op.loc22_3.7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.7: %SubobjectDestroy.WithSelf.Op.type.6870fd.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.8a3: %SubobjectDestroy.type = facet_value %Opt.37a, (%custom_witness.b80ef6.7) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d8c: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.8a3) [concrete]
// CHECK:STDOUT:   %Destroy.facet.3d6: %Destroy.type = facet_value %Opt.37a, (%DestroyImpl.impl_witness.d8c, %custom_witness.b80ef6.7) [concrete]
// CHECK:STDOUT:   %o.param_patt.3ed: %pattern_type.090 = value_param_pattern [concrete]
// CHECK:STDOUT:   %o.patt.fb7: %pattern_type.090 = wrapper_binding_pattern o, %o.param_patt.3ed [concrete]
// CHECK:STDOUT:   %ThroughGeneric.type: type = fn_type @ThroughGeneric [concrete]
// CHECK:STDOUT:   %ThroughGeneric: %ThroughGeneric.type = struct_value () [concrete]
// CHECK:STDOUT:   %Keep.specific_fn: <specific function> = specific_function %Keep, @Keep(%A) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Concrete.decl: %Concrete.type = fn_decl @Concrete [concrete = constants.%Concrete] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.090 = out_param_pattern [concrete = constants.%return.param_patt.033]
// CHECK:STDOUT:     %return.patt: %pattern_type.090 = return_slot_pattern %return.param_patt, %Opt.loc21 [concrete = constants.%return.patt.752]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Opt.ref.loc21: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:     %A.ref.loc21: type = name_ref A, file.%A.decl [concrete = constants.%A]
// CHECK:STDOUT:     %Opt.loc21: type = class_type @Opt, @Opt(constants.%A) [concrete = constants.%Opt.37a]
// CHECK:STDOUT:     %.loc21_23.2: Core.Form = init_form %Opt.loc21 [concrete = constants.%.c81]
// CHECK:STDOUT:     %return.param: ref %Opt.37a = out_param call_param0
// CHECK:STDOUT:     %return: ref %Opt.37a = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ThroughGeneric.decl: %ThroughGeneric.type = fn_decl @ThroughGeneric [concrete = constants.%ThroughGeneric] {
// CHECK:STDOUT:     %o.param_patt: %pattern_type.090 = value_param_pattern [concrete = constants.%o.param_patt.3ed]
// CHECK:STDOUT:     %o.patt: %pattern_type.090 = wrapper_binding_pattern o, %o.param_patt [concrete = constants.%o.patt.fb7]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.090 = out_param_pattern [concrete = constants.%return.param_patt.033]
// CHECK:STDOUT:     %return.patt: %pattern_type.090 = return_slot_pattern %return.param_patt, %Opt.loc26_38 [concrete = constants.%return.patt.752]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Opt.ref.loc26_33: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:     %A.ref.loc26_37: type = name_ref A, file.%A.decl [concrete = constants.%A]
// CHECK:STDOUT:     %Opt.loc26_38: type = class_type @Opt, @Opt(constants.%A) [concrete = constants.%Opt.37a]
// CHECK:STDOUT:     %.loc26_38.2: Core.Form = init_form %Opt.loc26_38 [concrete = constants.%.c81]
// CHECK:STDOUT:     %o.param: %Opt.37a = value_param call_param0
// CHECK:STDOUT:     %.loc26_27: type = splice_block %Opt.loc26_27 [concrete = constants.%Opt.37a] {
// CHECK:STDOUT:       %Opt.ref.loc26_22: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:       %A.ref.loc26_26: type = name_ref A, file.%A.decl [concrete = constants.%A]
// CHECK:STDOUT:       %Opt.loc26_27: type = class_type @Opt, @Opt(constants.%A) [concrete = constants.%Opt.37a]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %o: %Opt.37a = wrapper_binding o, %o.param
// CHECK:STDOUT:     %return.param: ref %Opt.37a = out_param call_param1
// CHECK:STDOUT:     %return: ref %Opt.37a = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Concrete() -> out %return.param: %Opt.37a {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.var: ref %Opt.37a = var_storage %c.var_patt
// CHECK:STDOUT:   %Opt.ref.loc22_19: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:   %A.ref.loc22_23: type = name_ref A, file.%A.decl [concrete = constants.%A]
// CHECK:STDOUT:   %Opt.loc22_24: type = class_type @Opt, @Opt(constants.%A) [concrete = constants.%Opt.37a]
// CHECK:STDOUT:   %.loc22_25: %Opt.37a = specific_constant @Opt.%None, @Opt(constants.%A) [concrete = constants.%Opt.val.498]
// CHECK:STDOUT:   %None.ref: %Opt.37a = name_ref None, %.loc22_25 [concrete = constants.%Opt.val.498]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0.loc22: %.7b5 = impl_witness_access constants.%custom_witness.bab, element0 [concrete = constants.%Copy.WithSelf.Op.416]
// CHECK:STDOUT:   %bound_method.loc22: <bound method> = bound_method %None.ref, %impl.elem0.loc22 [concrete = constants.%Copy.WithSelf.Op.bound]
// CHECK:STDOUT:   %.loc22_3.1: ref %Opt.37a = splice_block %c.var {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call.loc22: init %Opt.37a to %.loc22_3.1 = call %bound_method.loc22(%None.ref) [concrete = constants.%Opt.val.498]
// CHECK:STDOUT:   assign %c.var, %Copy.WithSelf.Op.call.loc22
// CHECK:STDOUT:   %.loc22_15: type = splice_block %Opt.loc22_15 [concrete = constants.%Opt.37a] {
// CHECK:STDOUT:     %Opt.ref.loc22_10: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:     %A.ref.loc22_14: type = name_ref A, file.%A.decl [concrete = constants.%A]
// CHECK:STDOUT:     %Opt.loc22_15: type = class_type @Opt, @Opt(constants.%A) [concrete = constants.%Opt.37a]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %c: ref %Opt.37a = wrapper_binding c, %c.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %c.patt: %pattern_type.090 = ref_binding_pattern c [concrete = constants.%c.patt]
// CHECK:STDOUT:     %c.var_patt: %pattern_type.090 = var_pattern %c.patt [concrete = constants.%c.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %c.ref: ref %Opt.37a = name_ref c, %c
// CHECK:STDOUT:   %.loc23: %Opt.37a = acquire_value %c.ref
// CHECK:STDOUT:   %impl.elem0.loc23: %.7b5 = impl_witness_access constants.%custom_witness.bab, element0 [concrete = constants.%Copy.WithSelf.Op.416]
// CHECK:STDOUT:   %bound_method.loc23: <bound method> = bound_method %.loc23, %impl.elem0.loc23
// CHECK:STDOUT:   %.loc21_23.1: ref %Opt.37a = splice_block %return.param {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call.loc23: init %Opt.37a to %.loc21_23.1 = call %bound_method.loc23(%.loc23)
// CHECK:STDOUT:   %Destroy.facet.loc22_3.1: %Destroy.type = facet_value constants.%Opt.37a, (constants.%DestroyImpl.impl_witness.d8c, constants.%custom_witness.b80ef6.7) [concrete = constants.%Destroy.facet.3d6]
// CHECK:STDOUT:   %.loc22_3.2: %Destroy.type = converted constants.%Opt.37a, %Destroy.facet.loc22_3.1 [concrete = constants.%Destroy.facet.3d6]
// CHECK:STDOUT:   %Destroy.facet.loc22_3.2: %Destroy.type = facet_value constants.%Opt.37a, (constants.%DestroyImpl.impl_witness.d8c, constants.%custom_witness.b80ef6.7) [concrete = constants.%Destroy.facet.3d6]
// CHECK:STDOUT:   %.loc22_3.3: %Destroy.type = converted constants.%Opt.37a, %Destroy.facet.loc22_3.2 [concrete = constants.%Destroy.facet.3d6]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%c.var)
// CHECK:STDOUT:   return %Copy.WithSelf.Op.call.loc23 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.1(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.3(%self.param: ref %A) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.4(%self.param: ref %tuple.type.571) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %A = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc22_3.1: %Destroy.type = facet_value constants.%A, (constants.%DestroyImpl.impl_witness.20b, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.96c]
// CHECK:STDOUT:   %.loc22_3.1: %Destroy.type = converted constants.%A, %Destroy.facet.loc22_3.1 [concrete = constants.%Destroy.facet.96c]
// CHECK:STDOUT:   %Destroy.facet.loc22_3.2: %Destroy.type = facet_value constants.%A, (constants.%DestroyImpl.impl_witness.20b, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.96c]
// CHECK:STDOUT:   %.loc22_3.2: %Destroy.type = converted constants.%A, %Destroy.facet.loc22_3.2 [concrete = constants.%Destroy.facet.96c]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.5(%self.param: ref %.9ee) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.6(%self.param: ref %struct_type.discriminant.payload.649) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc22_3.1: ref %.9ee = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc22_3.1: %Destroy.type = facet_value constants.%.9ee, (constants.%DestroyImpl.impl_witness.3c3, constants.%custom_witness.b80ef6.5) [concrete = constants.%Destroy.facet.7d1]
// CHECK:STDOUT:   %.loc22_3.2: %Destroy.type = converted constants.%.9ee, %Destroy.facet.loc22_3.1 [concrete = constants.%Destroy.facet.7d1]
// CHECK:STDOUT:   %Destroy.facet.loc22_3.2: %Destroy.type = facet_value constants.%.9ee, (constants.%DestroyImpl.impl_witness.3c3, constants.%custom_witness.b80ef6.5) [concrete = constants.%Destroy.facet.7d1]
// CHECK:STDOUT:   %.loc22_3.3: %Destroy.type = converted constants.%.9ee, %Destroy.facet.loc22_3.2 [concrete = constants.%Destroy.facet.7d1]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc22_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc22_3.1)
// CHECK:STDOUT:   %.loc22_3.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc22_3.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc22_3.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc22_3.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc22_3.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc22_3.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc22_3.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc22_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc22_3.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22_3.7(%self.param: ref %Opt.37a) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @ThroughGeneric(%o.param: %Opt.37a) -> out %return.param: %Opt.37a {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Keep.ref: %Keep.type = name_ref Keep, file.%Keep.decl [concrete = constants.%Keep]
// CHECK:STDOUT:   %o.ref: %Opt.37a = name_ref o, %o
// CHECK:STDOUT:   %Keep.specific_fn: <specific function> = specific_function %Keep.ref, @Keep(constants.%A) [concrete = constants.%Keep.specific_fn]
// CHECK:STDOUT:   %.loc26_38.1: ref %Opt.37a = splice_block %return.param {}
// CHECK:STDOUT:   %Keep.call: init %Opt.37a to %.loc26_38.1 = call %Keep.specific_fn(%o.ref)
// CHECK:STDOUT:   return %Keep.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
