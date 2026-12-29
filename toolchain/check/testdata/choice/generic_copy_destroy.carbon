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

impl A as Core.Copy {
  fn Op(self) -> Self = "primitive_copy";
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

// CHECK:STDERR:        ╭─┤ fail_nontrivial_through_generic.carbon:[[@LINE+13]]:1
// CHECK:STDERR: ->     │ choice Opt(T: type) {
// CHECK:STDERR:        · ┳━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        · ┗━━┫ error: choice alternative payload type `C` is not trivially copyable and
// CHECK:STDERR:        ·    ┃        destructible in this specific
// CHECK:STDERR:        ·    ┃        [ChoicePayloadNotTrivialInSpecific]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │ fn F(o: Opt(C)) -> Opt(C) {
// CHECK:STDERR:        ·      ────┬────
// CHECK:STDERR:        ·          ╰──┤ in monomorphization of `Opt(C)` here [ResolvingSpecificHere]
// CHECK:STDERR:        ·          ╰────┤ in completion of type `Opt(C)` here [InTypeCompletion]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice Opt(T: type) {
  Some(value: T),
  None
}

fn Keep[T: type](o: Opt(T)) -> Opt(T) {
  var local: Opt(T) = o;
  return local;
}

fn F(o: Opt(C)) -> Opt(C) {
  return Keep(o);
}

// CHECK:STDOUT: --- symbolic_var.carbon = $symbolic_var
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen.e58: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.e48: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.f66: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Opt.type: type = parameterized_class_name_type @Opt [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Opt.generic: %Opt.type = struct_value () [concrete]
// CHECK:STDOUT:   %Opt.bb7ab0.1: type = class_type @Opt, @Opt(%T.d9f) [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %.3091c8.1: Core.Form = init_form %Opt.bb7ab0.1 [symbolic]
// CHECK:STDOUT:   %pattern_type.491d5a.1: type = pattern_type %Opt.bb7ab0.1 [symbolic]
// CHECK:STDOUT:   %return.param_patt.baa88c.1: %pattern_type.491d5a.1 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.e19ed2.1: %pattern_type.491d5a.1 = return_slot_pattern %return.param_patt.baa88c.1, %Opt.bb7ab0.1 [symbolic]
// CHECK:STDOUT:   %Opt.Some.type.949e3d.1: type = fn_type @Opt.Some, @Opt(%T.d9f) [symbolic]
// CHECK:STDOUT:   %Opt.Some.72751c.1: %Opt.Some.type.949e3d.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %require_complete.d153e0.1: <witness> = require_complete_type %Opt.bb7ab0.1 [symbolic]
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
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %bound_method.86b: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %o.param_patt.8c8e59.1: %pattern_type.491d5a.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %o.patt.165402.1: %pattern_type.491d5a.1 = wrapper_binding_pattern o, %o.param_patt.8c8e59.1 [symbolic]
// CHECK:STDOUT:   %Keep.type: type = fn_type @Keep [concrete]
// CHECK:STDOUT:   %Keep: %Keep.type = struct_value () [concrete]
// CHECK:STDOUT:   %local.patt.950d9e.1: %pattern_type.491d5a.1 = ref_binding_pattern local [symbolic]
// CHECK:STDOUT:   %local.var_patt.f85fc7.1: %pattern_type.491d5a.1 = var_pattern %local.patt.950d9e.1 [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.9ca4bb.1: <witness> = lookup_impl_witness %Opt.bb7ab0.1, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet.80b275.1: %Copy.type = facet_value %Opt.bb7ab0.1, (%Copy.lookup_impl_witness.9ca4bb.1) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c57ec6.1: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.80b275.1) [symbolic]
// CHECK:STDOUT:   %.831557.1: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c57ec6.1, %Copy.facet.80b275.1 [symbolic]
// CHECK:STDOUT:   %impl.elem0.a9e17c.1: %.831557.1 = impl_witness_access %Copy.lookup_impl_witness.9ca4bb.1, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.4c7439.1: <specific function> = specific_impl_function %impl.elem0.a9e17c.1, @Copy.WithSelf.Op.1(%Copy.facet.80b275.1) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.75334c.1: <witness> = lookup_impl_witness %Opt.bb7ab0.1, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.4db85c.1: <witness> = lookup_impl_witness %Opt.bb7ab0.1, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet.a9ea06.1: %Destroy.type = facet_value %Opt.bb7ab0.1, (%DestroyImpl.lookup_impl_witness.75334c.1, %SubobjectDestroy.lookup_impl_witness.4db85c.1) [symbolic]
// CHECK:STDOUT:   %U.patt.f66: %pattern_type.e48 = symbolic_binding_pattern U, 0 [symbolic]
// CHECK:STDOUT:   %U.d9f: type = symbolic_binding U, 0 [symbolic]
// CHECK:STDOUT:   %Opt.bb7ab0.2: type = class_type @Opt, @Opt(%U.d9f) [symbolic]
// CHECK:STDOUT:   %pattern_type.491d5a.2: type = pattern_type %Opt.bb7ab0.2 [symbolic]
// CHECK:STDOUT:   %o.param_patt.8c8e59.2: %pattern_type.491d5a.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %o.patt.165402.2: %pattern_type.491d5a.2 = wrapper_binding_pattern o, %o.param_patt.8c8e59.2 [symbolic]
// CHECK:STDOUT:   %.3091c8.2: Core.Form = init_form %Opt.bb7ab0.2 [symbolic]
// CHECK:STDOUT:   %return.param_patt.baa88c.2: %pattern_type.491d5a.2 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.e19ed2.2: %pattern_type.491d5a.2 = return_slot_pattern %return.param_patt.baa88c.2, %Opt.bb7ab0.2 [symbolic]
// CHECK:STDOUT:   %Outer.type: type = fn_type @Outer [concrete]
// CHECK:STDOUT:   %Outer: %Outer.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.d153e0.2: <witness> = require_complete_type %Opt.bb7ab0.2 [symbolic]
// CHECK:STDOUT:   %Keep.specific_fn.02e: <specific function> = specific_function %Keep, @Keep(%U.d9f) [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.f670f2.1: type = class_type @Int, @Int(%N) [symbolic]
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
// CHECK:STDOUT:   %Opt.Some.type.dcb: type = fn_type @Opt.Some, @Opt(%i32) [concrete]
// CHECK:STDOUT:   %Opt.Some.639: %Opt.Some.type.dcb = struct_value () [concrete]
// CHECK:STDOUT:   %uninit.96b: %.ece = uninitialized_value [concrete]
// CHECK:STDOUT:   %Opt.val.306: %Opt.90b = struct_value (%int_1.5c2, %uninit.96b) [concrete]
// CHECK:STDOUT:   %pattern_type.52f: type = pattern_type %Opt.90b [concrete]
// CHECK:STDOUT:   %a.patt.853: %pattern_type.52f = ref_binding_pattern a [concrete]
// CHECK:STDOUT:   %a.var_patt: %pattern_type.52f = var_pattern %a.patt.853 [concrete]
// CHECK:STDOUT:   %int_7.29f: Core.IntLiteral = int_value 7 [concrete]
// CHECK:STDOUT:   %.26f: Core.Form = init_form %Opt.90b [concrete]
// CHECK:STDOUT:   %return.param_patt.b9f: %pattern_type.52f = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.d30: %pattern_type.52f = return_slot_pattern %return.param_patt.b9f, %Opt.90b [concrete]
// CHECK:STDOUT:   %Opt.Some.specific_fn: <specific function> = specific_function %Opt.Some.639, @Opt.Some(%i32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.c90: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.c07: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.196: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.6f9, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.d40: %ImplicitAs.type.c90 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.196) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.3a0: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.d40) [concrete]
// CHECK:STDOUT:   %.be9: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.3a0, %ImplicitAs.facet.d40 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.0da(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.cf4 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.981: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.4f6: <bound method> = bound_method %int_7.29f, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_7.a13: %i32 = int_value 7 [concrete]
// CHECK:STDOUT:   %o.param_patt.491: %pattern_type.52f = value_param_pattern [concrete]
// CHECK:STDOUT:   %o.patt.067: %pattern_type.52f = wrapper_binding_pattern o, %o.param_patt.491 [concrete]
// CHECK:STDOUT:   %Outer.specific_fn: <specific function> = specific_function %Outer, @Outer(%i32) [concrete]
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
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.loc19_42.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.900: %SubobjectDestroy.type = facet_value %Opt.90b, (%custom_witness.d60edf.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.086: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.900) [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.aad: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.310 [concrete]
// CHECK:STDOUT:   %bound_method.6e8: <bound method> = bound_method %int_1.5c2, %UInt.as.EqWith.impl.Equal.specific_fn.c9f [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.d60 [concrete]
// CHECK:STDOUT:   %bound_method.121: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9 [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %local.patt.950d9e.2: %pattern_type.491d5a.2 = ref_binding_pattern local [symbolic]
// CHECK:STDOUT:   %local.var_patt.f85fc7.2: %pattern_type.491d5a.2 = var_pattern %local.patt.950d9e.2 [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.9ca4bb.2: <witness> = lookup_impl_witness %Opt.bb7ab0.2, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet.80b275.2: %Copy.type = facet_value %Opt.bb7ab0.2, (%Copy.lookup_impl_witness.9ca4bb.2) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c57ec6.2: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.80b275.2) [symbolic]
// CHECK:STDOUT:   %.831557.2: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c57ec6.2, %Copy.facet.80b275.2 [symbolic]
// CHECK:STDOUT:   %impl.elem0.a9e17c.2: %.831557.2 = impl_witness_access %Copy.lookup_impl_witness.9ca4bb.2, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.4c7439.2: <specific function> = specific_impl_function %impl.elem0.a9e17c.2, @Copy.WithSelf.Op.1(%Copy.facet.80b275.2) [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.75334c.2: <witness> = lookup_impl_witness %Opt.bb7ab0.2, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.4db85c.2: <witness> = lookup_impl_witness %Opt.bb7ab0.2, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet.a9ea06.2: %Destroy.type = facet_value %Opt.bb7ab0.2, (%DestroyImpl.lookup_impl_witness.75334c.2, %SubobjectDestroy.lookup_impl_witness.4db85c.2) [symbolic]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.8a6dd0.2: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.a9ea06.2) [symbolic]
// CHECK:STDOUT:   %Keep.specific_fn.e91: <specific function> = specific_function %Keep, @Keep(%i32) [concrete]
// CHECK:STDOUT:   %local.patt.254: %pattern_type.52f = ref_binding_pattern local [concrete]
// CHECK:STDOUT:   %local.var_patt.fc6: %pattern_type.52f = var_pattern %local.patt.254 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.2ae: type = fn_type @Copy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.5ce: %Copy.WithSelf.Op.type.2ae = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.579: <witness> = custom_witness (%Copy.WithSelf.Op.5ce), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.650: %Copy.type = facet_value %Opt.90b, (%custom_witness.579) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.e88: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.650) [concrete]
// CHECK:STDOUT:   %.d97: type = fn_type_with_self_type %Copy.WithSelf.Op.type.e88, %Copy.facet.650 [concrete]
// CHECK:STDOUT:   %Destroy.facet.ca0: %Destroy.type = facet_value %Opt.90b, (%DestroyImpl.impl_witness.086, %custom_witness.d60edf.8) [concrete]
// CHECK:STDOUT:   %SelfDestruct.specific_fn.e49: <specific function> = specific_function %SelfDestruct, @SelfDestruct(%Destroy.facet.ca0) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.6f5a: @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.536) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.0da.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.c07)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.6f9 = impl_witness_table (%Core.import_ref.6f5a), @Core.IntLiteral.as.ImplicitAs.impl.0da [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT:   %Core.import_ref.770450.2 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.62c: @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.type.2 (%Int.as.SubWith.impl.Op.type.71af51.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.2 (constants.%Int.as.SubWith.impl.Op.e9451c.1)]
// CHECK:STDOUT:   %SubWith.impl_witness_table.cfe = impl_witness_table (%Core.import_ref.770450.2, %Core.import_ref.62c), @Int.as.SubWith.impl.393 [concrete]
// CHECK:STDOUT:   %Core.Op.21a: @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.type.1 (%Int.as.SubWith.impl.Op.type.71af51.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.SubWith.impl.393.%Int.as.SubWith.impl.Op.1 (constants.%Int.as.SubWith.impl.Op.e9451c.2)]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %Opt.Some.decl: @Opt.%Opt.Some.type (%Opt.Some.type.949e3d.1) = fn_decl @Opt.Some [symbolic = @Opt.%Opt.Some (constants.%Opt.Some.72751c.1)] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Keep.decl: %Keep.type = fn_decl @Keep [concrete = constants.%Keep] {
// CHECK:STDOUT:     %T.patt.loc9_10.1: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc9_10.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:     %o.param_patt.loc9_19.1: @Keep.%pattern_type (%pattern_type.491d5a.1) = value_param_pattern [symbolic = %o.param_patt.loc9_19.2 (constants.%o.param_patt.8c8e59.1)]
// CHECK:STDOUT:     %o.patt.loc9_19.1: @Keep.%pattern_type (%pattern_type.491d5a.1) = wrapper_binding_pattern o, %o.param_patt.loc9_19.1 [symbolic = %o.patt.loc9_19.2 (constants.%o.patt.165402.1)]
// CHECK:STDOUT:     %return.param_patt.loc9_37.1: @Keep.%pattern_type (%pattern_type.491d5a.1) = out_param_pattern [symbolic = %return.param_patt.loc9_37.2 (constants.%return.param_patt.baa88c.1)]
// CHECK:STDOUT:     %return.patt.loc9_29.1: @Keep.%pattern_type (%pattern_type.491d5a.1) = return_slot_pattern %return.param_patt.loc9_37.1, %Opt.loc9_37 [symbolic = %return.patt.loc9_29.2 (constants.%return.patt.e19ed2.1)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Opt.ref.loc9_32: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:     %T.ref.loc9_36: type = name_ref T, %T.loc9_10.2 [symbolic = %T.loc9_10.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %Opt.loc9_37: type = class_type @Opt, @Opt(constants.%T.d9f) [symbolic = %Opt.loc9_26.1 (constants.%Opt.bb7ab0.1)]
// CHECK:STDOUT:     %.loc9_37.3: Core.Form = init_form %Opt.loc9_37 [symbolic = %.loc9_37.2 (constants.%.3091c8.1)]
// CHECK:STDOUT:     %.loc9_12.1: type = splice_block %.loc9_12.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %.loc9_12.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc9_10.2: type = symbolic_binding T, 0 [symbolic = %T.loc9_10.1 (constants.%T.d9f)]
// CHECK:STDOUT:     %o.param: @Keep.%Opt.loc9_26.1 (%Opt.bb7ab0.1) = value_param call_param0
// CHECK:STDOUT:     %.loc9_26: type = splice_block %Opt.loc9_26.2 [symbolic = %Opt.loc9_26.1 (constants.%Opt.bb7ab0.1)] {
// CHECK:STDOUT:       %Opt.ref.loc9_21: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:       %T.ref.loc9_25: type = name_ref T, %T.loc9_10.2 [symbolic = %T.loc9_10.1 (constants.%T.d9f)]
// CHECK:STDOUT:       %Opt.loc9_26.2: type = class_type @Opt, @Opt(constants.%T.d9f) [symbolic = %Opt.loc9_26.1 (constants.%Opt.bb7ab0.1)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %o: @Keep.%Opt.loc9_26.1 (%Opt.bb7ab0.1) = wrapper_binding o, %o.param
// CHECK:STDOUT:     %return.param: ref @Keep.%Opt.loc9_26.1 (%Opt.bb7ab0.1) = out_param call_param1
// CHECK:STDOUT:     %return: ref @Keep.%Opt.loc9_26.1 (%Opt.bb7ab0.1) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Outer.decl: %Outer.type = fn_decl @Outer [concrete = constants.%Outer] {
// CHECK:STDOUT:     %U.patt.loc14_11.1: %pattern_type.e48 = symbolic_binding_pattern U, 0 [symbolic = %U.patt.loc14_11.2 (constants.%U.patt.f66)]
// CHECK:STDOUT:     %o.param_patt.loc14_20.1: @Outer.%pattern_type (%pattern_type.491d5a.2) = value_param_pattern [symbolic = %o.param_patt.loc14_20.2 (constants.%o.param_patt.8c8e59.2)]
// CHECK:STDOUT:     %o.patt.loc14_20.1: @Outer.%pattern_type (%pattern_type.491d5a.2) = wrapper_binding_pattern o, %o.param_patt.loc14_20.1 [symbolic = %o.patt.loc14_20.2 (constants.%o.patt.165402.2)]
// CHECK:STDOUT:     %return.param_patt.loc14_38.1: @Outer.%pattern_type (%pattern_type.491d5a.2) = out_param_pattern [symbolic = %return.param_patt.loc14_38.2 (constants.%return.param_patt.baa88c.2)]
// CHECK:STDOUT:     %return.patt.loc14_30.1: @Outer.%pattern_type (%pattern_type.491d5a.2) = return_slot_pattern %return.param_patt.loc14_38.1, %Opt.loc14_38 [symbolic = %return.patt.loc14_30.2 (constants.%return.patt.e19ed2.2)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Opt.ref.loc14_33: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:     %U.ref.loc14_37: type = name_ref U, %U.loc14_11.2 [symbolic = %U.loc14_11.1 (constants.%U.d9f)]
// CHECK:STDOUT:     %Opt.loc14_38: type = class_type @Opt, @Opt(constants.%U.d9f) [symbolic = %Opt.loc14_27.1 (constants.%Opt.bb7ab0.2)]
// CHECK:STDOUT:     %.loc14_38.3: Core.Form = init_form %Opt.loc14_38 [symbolic = %.loc14_38.2 (constants.%.3091c8.2)]
// CHECK:STDOUT:     %.loc14_13.1: type = splice_block %.loc14_13.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen.e58]
// CHECK:STDOUT:       %.loc14_13.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %U.loc14_11.2: type = symbolic_binding U, 0 [symbolic = %U.loc14_11.1 (constants.%U.d9f)]
// CHECK:STDOUT:     %o.param: @Outer.%Opt.loc14_27.1 (%Opt.bb7ab0.2) = value_param call_param0
// CHECK:STDOUT:     %.loc14_27: type = splice_block %Opt.loc14_27.2 [symbolic = %Opt.loc14_27.1 (constants.%Opt.bb7ab0.2)] {
// CHECK:STDOUT:       %Opt.ref.loc14_22: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:       %U.ref.loc14_26: type = name_ref U, %U.loc14_11.2 [symbolic = %U.loc14_11.1 (constants.%U.d9f)]
// CHECK:STDOUT:       %Opt.loc14_27.2: type = class_type @Opt, @Opt(constants.%U.d9f) [symbolic = %Opt.loc14_27.1 (constants.%Opt.bb7ab0.2)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %o: @Outer.%Opt.loc14_27.1 (%Opt.bb7ab0.2) = wrapper_binding o, %o.param
// CHECK:STDOUT:     %return.param: ref @Outer.%Opt.loc14_27.1 (%Opt.bb7ab0.2) = out_param call_param1
// CHECK:STDOUT:     %return: ref @Outer.%Opt.loc14_27.1 (%Opt.bb7ab0.2) = return_slot %return.param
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
// CHECK:STDOUT:   %T.patt.loc9_10.2: %pattern_type.e48 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc9_10.2 (constants.%T.patt.f66)]
// CHECK:STDOUT:   %T.loc9_10.1: type = symbolic_binding T, 0 [symbolic = %T.loc9_10.1 (constants.%T.d9f)]
// CHECK:STDOUT:   %Opt.loc9_26.1: type = class_type @Opt, @Opt(%T.loc9_10.1) [symbolic = %Opt.loc9_26.1 (constants.%Opt.bb7ab0.1)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Opt.loc9_26.1 [symbolic = %pattern_type (constants.%pattern_type.491d5a.1)]
// CHECK:STDOUT:   %o.param_patt.loc9_19.2: @Keep.%pattern_type (%pattern_type.491d5a.1) = value_param_pattern [symbolic = %o.param_patt.loc9_19.2 (constants.%o.param_patt.8c8e59.1)]
// CHECK:STDOUT:   %o.patt.loc9_19.2: @Keep.%pattern_type (%pattern_type.491d5a.1) = wrapper_binding_pattern o, %o.param_patt.loc9_19.2 [symbolic = %o.patt.loc9_19.2 (constants.%o.patt.165402.1)]
// CHECK:STDOUT:   %.loc9_37.2: Core.Form = init_form %Opt.loc9_26.1 [symbolic = %.loc9_37.2 (constants.%.3091c8.1)]
// CHECK:STDOUT:   %return.param_patt.loc9_37.2: @Keep.%pattern_type (%pattern_type.491d5a.1) = out_param_pattern [symbolic = %return.param_patt.loc9_37.2 (constants.%return.param_patt.baa88c.1)]
// CHECK:STDOUT:   %return.patt.loc9_29.2: @Keep.%pattern_type (%pattern_type.491d5a.1) = return_slot_pattern %return.param_patt.loc9_37.2, %Opt.loc9_26.1 [symbolic = %return.patt.loc9_29.2 (constants.%return.patt.e19ed2.1)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %Opt.loc9_26.1 [symbolic = %require_complete (constants.%require_complete.d153e0.1)]
// CHECK:STDOUT:   %local.patt.loc10_12.2: @Keep.%pattern_type (%pattern_type.491d5a.1) = ref_binding_pattern local [symbolic = %local.patt.loc10_12.2 (constants.%local.patt.950d9e.1)]
// CHECK:STDOUT:   %local.var_patt.loc10_3.2: @Keep.%pattern_type (%pattern_type.491d5a.1) = var_pattern %local.patt.loc10_12.2 [symbolic = %local.var_patt.loc10_3.2 (constants.%local.var_patt.f85fc7.1)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %Opt.loc9_26.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.9ca4bb.1)]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %Opt.loc9_26.1, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet (constants.%Copy.facet.80b275.1)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.c57ec6.1)]
// CHECK:STDOUT:   %.loc10_23: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet [symbolic = %.loc10_23 (constants.%.831557.1)]
// CHECK:STDOUT:   %impl.elem0.loc10_23.2: @Keep.%.loc10_23 (%.831557.1) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc10_23.2 (constants.%impl.elem0.a9e17c.1)]
// CHECK:STDOUT:   %specific_impl_fn.loc10_23.2: <specific function> = specific_impl_function %impl.elem0.loc10_23.2, @Copy.WithSelf.Op.1(%Copy.facet) [symbolic = %specific_impl_fn.loc10_23.2 (constants.%specific_impl_fn.4c7439.1)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %Opt.loc9_26.1, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.75334c.1)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %Opt.loc9_26.1, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness.4db85c.1)]
// CHECK:STDOUT:   %Destroy.facet.loc10_3.3: %Destroy.type = facet_value %Opt.loc9_26.1, (%DestroyImpl.lookup_impl_witness, %SubobjectDestroy.lookup_impl_witness) [symbolic = %Destroy.facet.loc10_3.3 (constants.%Destroy.facet.a9ea06.1)]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%o.param: @Keep.%Opt.loc9_26.1 (%Opt.bb7ab0.1)) -> out %return.param: @Keep.%Opt.loc9_26.1 (%Opt.bb7ab0.1) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %local.var: ref @Keep.%Opt.loc9_26.1 (%Opt.bb7ab0.1) = var_storage %local.var_patt.loc10_3.1
// CHECK:STDOUT:     %o.ref: @Keep.%Opt.loc9_26.1 (%Opt.bb7ab0.1) = name_ref o, %o
// CHECK:STDOUT:     %impl.elem0.loc10_23.1: @Keep.%.loc10_23 (%.831557.1) = impl_witness_access constants.%Copy.lookup_impl_witness.9ca4bb.1, element0 [symbolic = %impl.elem0.loc10_23.2 (constants.%impl.elem0.a9e17c.1)]
// CHECK:STDOUT:     %bound_method.loc10_23.1: <bound method> = bound_method %o.ref, %impl.elem0.loc10_23.1
// CHECK:STDOUT:     %specific_impl_fn.loc10_23.1: <specific function> = specific_impl_function %impl.elem0.loc10_23.1, @Copy.WithSelf.Op.1(constants.%Copy.facet.80b275.1) [symbolic = %specific_impl_fn.loc10_23.2 (constants.%specific_impl_fn.4c7439.1)]
// CHECK:STDOUT:     %bound_method.loc10_23.2: <bound method> = bound_method %o.ref, %specific_impl_fn.loc10_23.1
// CHECK:STDOUT:     %.loc10_3.1: ref @Keep.%Opt.loc9_26.1 (%Opt.bb7ab0.1) = splice_block %local.var {}
// CHECK:STDOUT:     %Copy.WithSelf.Op.call.loc10: init @Keep.%Opt.loc9_26.1 (%Opt.bb7ab0.1) to %.loc10_3.1 = call %bound_method.loc10_23.2(%o.ref)
// CHECK:STDOUT:     assign %local.var, %Copy.WithSelf.Op.call.loc10
// CHECK:STDOUT:     %.loc10_19: type = splice_block %Opt.loc10 [symbolic = %Opt.loc9_26.1 (constants.%Opt.bb7ab0.1)] {
// CHECK:STDOUT:       %Opt.ref.loc10: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:       %T.ref.loc10: type = name_ref T, %T.loc9_10.2 [symbolic = %T.loc9_10.1 (constants.%T.d9f)]
// CHECK:STDOUT:       %Opt.loc10: type = class_type @Opt, @Opt(constants.%T.d9f) [symbolic = %Opt.loc9_26.1 (constants.%Opt.bb7ab0.1)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %local: ref @Keep.%Opt.loc9_26.1 (%Opt.bb7ab0.1) = wrapper_binding local, %local.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %local.patt.loc10_12.1: @Keep.%pattern_type (%pattern_type.491d5a.1) = ref_binding_pattern local [symbolic = %local.patt.loc10_12.2 (constants.%local.patt.950d9e.1)]
// CHECK:STDOUT:       %local.var_patt.loc10_3.1: @Keep.%pattern_type (%pattern_type.491d5a.1) = var_pattern %local.patt.loc10_12.1 [symbolic = %local.var_patt.loc10_3.2 (constants.%local.var_patt.f85fc7.1)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %local.ref: ref @Keep.%Opt.loc9_26.1 (%Opt.bb7ab0.1) = name_ref local, %local
// CHECK:STDOUT:     %.loc11: @Keep.%Opt.loc9_26.1 (%Opt.bb7ab0.1) = acquire_value %local.ref
// CHECK:STDOUT:     %impl.elem0.loc11: @Keep.%.loc10_23 (%.831557.1) = impl_witness_access constants.%Copy.lookup_impl_witness.9ca4bb.1, element0 [symbolic = %impl.elem0.loc10_23.2 (constants.%impl.elem0.a9e17c.1)]
// CHECK:STDOUT:     %bound_method.loc11_10.1: <bound method> = bound_method %.loc11, %impl.elem0.loc11
// CHECK:STDOUT:     %specific_impl_fn.loc11: <specific function> = specific_impl_function %impl.elem0.loc11, @Copy.WithSelf.Op.1(constants.%Copy.facet.80b275.1) [symbolic = %specific_impl_fn.loc10_23.2 (constants.%specific_impl_fn.4c7439.1)]
// CHECK:STDOUT:     %bound_method.loc11_10.2: <bound method> = bound_method %.loc11, %specific_impl_fn.loc11
// CHECK:STDOUT:     %.loc9_37.1: ref @Keep.%Opt.loc9_26.1 (%Opt.bb7ab0.1) = splice_block %return.param {}
// CHECK:STDOUT:     %Copy.WithSelf.Op.call.loc11: init @Keep.%Opt.loc9_26.1 (%Opt.bb7ab0.1) to %.loc9_37.1 = call %bound_method.loc11_10.2(%.loc11)
// CHECK:STDOUT:     %Destroy.facet.loc10_3.1: %Destroy.type = facet_value constants.%Opt.bb7ab0.1, (constants.%DestroyImpl.lookup_impl_witness.75334c.1, constants.%SubobjectDestroy.lookup_impl_witness.4db85c.1) [symbolic = %Destroy.facet.loc10_3.3 (constants.%Destroy.facet.a9ea06.1)]
// CHECK:STDOUT:     %.loc10_3.2: %Destroy.type = converted constants.%Opt.bb7ab0.1, %Destroy.facet.loc10_3.1 [symbolic = %Destroy.facet.loc10_3.3 (constants.%Destroy.facet.a9ea06.1)]
// CHECK:STDOUT:     %Destroy.facet.loc10_3.2: %Destroy.type = facet_value constants.%Opt.bb7ab0.1, (constants.%DestroyImpl.lookup_impl_witness.75334c.1, constants.%SubobjectDestroy.lookup_impl_witness.4db85c.1) [symbolic = %Destroy.facet.loc10_3.3 (constants.%Destroy.facet.a9ea06.1)]
// CHECK:STDOUT:     %.loc10_3.3: %Destroy.type = converted constants.%Opt.bb7ab0.1, %Destroy.facet.loc10_3.2 [symbolic = %Destroy.facet.loc10_3.3 (constants.%Destroy.facet.a9ea06.1)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:     %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%local.var)
// CHECK:STDOUT:     return %Copy.WithSelf.Op.call.loc11 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Outer(%U.loc14_11.2: type) {
// CHECK:STDOUT:   %U.patt.loc14_11.2: %pattern_type.e48 = symbolic_binding_pattern U, 0 [symbolic = %U.patt.loc14_11.2 (constants.%U.patt.f66)]
// CHECK:STDOUT:   %U.loc14_11.1: type = symbolic_binding U, 0 [symbolic = %U.loc14_11.1 (constants.%U.d9f)]
// CHECK:STDOUT:   %Opt.loc14_27.1: type = class_type @Opt, @Opt(%U.loc14_11.1) [symbolic = %Opt.loc14_27.1 (constants.%Opt.bb7ab0.2)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Opt.loc14_27.1 [symbolic = %pattern_type (constants.%pattern_type.491d5a.2)]
// CHECK:STDOUT:   %o.param_patt.loc14_20.2: @Outer.%pattern_type (%pattern_type.491d5a.2) = value_param_pattern [symbolic = %o.param_patt.loc14_20.2 (constants.%o.param_patt.8c8e59.2)]
// CHECK:STDOUT:   %o.patt.loc14_20.2: @Outer.%pattern_type (%pattern_type.491d5a.2) = wrapper_binding_pattern o, %o.param_patt.loc14_20.2 [symbolic = %o.patt.loc14_20.2 (constants.%o.patt.165402.2)]
// CHECK:STDOUT:   %.loc14_38.2: Core.Form = init_form %Opt.loc14_27.1 [symbolic = %.loc14_38.2 (constants.%.3091c8.2)]
// CHECK:STDOUT:   %return.param_patt.loc14_38.2: @Outer.%pattern_type (%pattern_type.491d5a.2) = out_param_pattern [symbolic = %return.param_patt.loc14_38.2 (constants.%return.param_patt.baa88c.2)]
// CHECK:STDOUT:   %return.patt.loc14_30.2: @Outer.%pattern_type (%pattern_type.491d5a.2) = return_slot_pattern %return.param_patt.loc14_38.2, %Opt.loc14_27.1 [symbolic = %return.patt.loc14_30.2 (constants.%return.patt.e19ed2.2)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %Opt.loc14_27.1 [symbolic = %require_complete (constants.%require_complete.d153e0.2)]
// CHECK:STDOUT:   %Keep.specific_fn.loc15_10.2: <specific function> = specific_function constants.%Keep, @Keep(%U.loc14_11.1) [symbolic = %Keep.specific_fn.loc15_10.2 (constants.%Keep.specific_fn.02e)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%o.param: @Outer.%Opt.loc14_27.1 (%Opt.bb7ab0.2)) -> out %return.param: @Outer.%Opt.loc14_27.1 (%Opt.bb7ab0.2) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %Keep.ref: %Keep.type = name_ref Keep, file.%Keep.decl [concrete = constants.%Keep]
// CHECK:STDOUT:     %o.ref: @Outer.%Opt.loc14_27.1 (%Opt.bb7ab0.2) = name_ref o, %o
// CHECK:STDOUT:     %Keep.specific_fn.loc15_10.1: <specific function> = specific_function %Keep.ref, @Keep(constants.%U.d9f) [symbolic = %Keep.specific_fn.loc15_10.2 (constants.%Keep.specific_fn.02e)]
// CHECK:STDOUT:     %.loc14_38.1: ref @Outer.%Opt.loc14_27.1 (%Opt.bb7ab0.2) = splice_block %return.param {}
// CHECK:STDOUT:     %Keep.call: init @Outer.%Opt.loc14_27.1 (%Opt.bb7ab0.2) to %.loc14_38.1 = call %Keep.specific_fn.loc15_10.1(%o.ref)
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
// CHECK:STDOUT:   %.loc19_35: %Opt.Some.type.dcb = specific_constant generated.%Opt.Some.decl, @Opt(constants.%i32) [concrete = constants.%Opt.Some.639]
// CHECK:STDOUT:   %Some.ref: %Opt.Some.type.dcb = name_ref Some, %.loc19_35 [concrete = constants.%Opt.Some.639]
// CHECK:STDOUT:   %int_7.loc19: Core.IntLiteral = int_value 7 [concrete = constants.%int_7.29f]
// CHECK:STDOUT:   %Opt.Some.specific_fn: <specific function> = specific_function %Some.ref, @Opt.Some(constants.%i32) [concrete = constants.%Opt.Some.specific_fn]
// CHECK:STDOUT:   %.loc19_42.1: ref %Opt.90b = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc19: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc19_41.1: <bound method> = bound_method %int_7.loc19, %impl.elem0.loc19 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.981]
// CHECK:STDOUT:   %specific_fn.loc19: <specific function> = specific_function %impl.elem0.loc19, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc19_41.2: <bound method> = bound_method %int_7.loc19, %specific_fn.loc19 [concrete = constants.%bound_method.4f6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19: init %i32 = call %bound_method.loc19_41.2(%int_7.loc19) [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc19_41.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc19_41.2: %i32 = converted %int_7.loc19, %.loc19_41.1 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %Opt.Some.call: init %Opt.90b to %.loc19_42.1 = call %Opt.Some.specific_fn(%.loc19_41.2)
// CHECK:STDOUT:   %Outer.specific_fn: <specific function> = specific_function %Outer.ref, @Outer(constants.%i32) [concrete = constants.%Outer.specific_fn]
// CHECK:STDOUT:   %.loc19_3: ref %Opt.90b = splice_block %a.var {}
// CHECK:STDOUT:   %.loc19_42.2: ref %Opt.90b = temporary %.loc19_42.1, %Opt.Some.call
// CHECK:STDOUT:   %.loc19_42.3: %Opt.90b = acquire_value %.loc19_42.2
// CHECK:STDOUT:   %Outer.call: init %Opt.90b to %.loc19_3 = call %Outer.specific_fn(%.loc19_42.3)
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
// CHECK:STDOUT:   %impl.elem0.loc21_24.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc21_24.1: <bound method> = bound_method %int_0, %impl.elem0.loc21_24.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:   %specific_fn.loc21_24.1: <specific function> = specific_function %impl.elem0.loc21_24.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc21_24.2: <bound method> = bound_method %int_0, %specific_fn.loc21_24.1 [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21_24: init %u1 = call %bound_method.loc21_24.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc21_24.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21_24 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc21_24.2: %u1 = converted %int_0, %.loc21_24.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc21_24.3: ref %u1 = class_element_access %a.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc21_24.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc21_24.3: <bound method> = bound_method %.loc21_24.2, %impl.elem0.loc21_24.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.fd1]
// CHECK:STDOUT:   %specific_fn.loc21_24.2: <specific function> = specific_function %impl.elem0.loc21_24.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc21_24.4: <bound method> = bound_method %.loc21_24.2, %specific_fn.loc21_24.2 [concrete = constants.%bound_method.c5d]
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
// CHECK:STDOUT:   %impl.elem1: %.2e1 = impl_witness_access constants.%SubWith.impl_witness.ddd, element1 [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.2]
// CHECK:STDOUT:   %bound_method.loc21_38.1: <bound method> = bound_method %v.ref, %impl.elem1
// CHECK:STDOUT:   %specific_fn.loc21_38: <specific function> = specific_function %impl.elem1, @Int.as.SubWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.specific_fn.ea7552.1]
// CHECK:STDOUT:   %bound_method.loc21_38.2: <bound method> = bound_method %v.ref, %specific_fn.loc21_38
// CHECK:STDOUT:   %.loc21_38: %Int.as.SubWith.impl.Op.type.1d0fca.1 = specific_constant imports.%Core.Op.21a, @Int.as.SubWith.impl.393(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.SubWith.impl.Op.type.1d0fca.1 = name_ref Op, %.loc21_38 [concrete = constants.%Int.as.SubWith.impl.Op.f0c2ea.1]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.bound: <bound method> = bound_method %v.ref, %Op.ref
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.SubWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet.d40) [concrete = constants.%Int.as.SubWith.impl.Op.specific_fn.ea7552.2]
// CHECK:STDOUT:   %bound_method.loc21_38.3: <bound method> = bound_method %v.ref, %Int.as.SubWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc21_40: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc21_40.1: <bound method> = bound_method %int_7.loc21, %impl.elem0.loc21_40 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.981]
// CHECK:STDOUT:   %specific_fn.loc21_40: <specific function> = specific_function %impl.elem0.loc21_40, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc21_40.2: <bound method> = bound_method %int_7.loc21, %specific_fn.loc21_40 [concrete = constants.%bound_method.4f6]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21_40: init %i32 = call %bound_method.loc21_40.2(%int_7.loc21) [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc21_40.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc21_40 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %.loc21_40.2: %i32 = converted %int_7.loc21, %.loc21_40.1 [concrete = constants.%int_7.a13]
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.call: init %i32 = call %bound_method.loc21_38.3(%v.ref, %.loc21_40.2)
// CHECK:STDOUT:   return %Int.as.SubWith.impl.Op.call
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc21:
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %expr_patt: %pattern_type.52f = expr_pattern %None.ref [concrete] in {
// CHECK:STDOUT:       %.loc22_10.2: %Opt.90b = specific_constant @Opt.%None, @Opt(constants.%i32) [concrete = constants.%Opt.val.306]
// CHECK:STDOUT:       %None.ref: %Opt.90b = name_ref None, %.loc22_10.2 [concrete = constants.%Opt.val.306]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc22_10.1: %Opt.90b = splice_block %None.ref [concrete = constants.%Opt.val.306] {
// CHECK:STDOUT:     %.loc22_10.2: %Opt.90b = specific_constant @Opt.%None, @Opt(constants.%i32) [concrete = constants.%Opt.val.306]
// CHECK:STDOUT:     %None.ref: %Opt.90b = name_ref None, %.loc22_10.2 [concrete = constants.%Opt.val.306]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %int_1.loc22_16: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc22_16.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc22_16.1: <bound method> = bound_method %int_1.loc22_16, %impl.elem0.loc22_16.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.14f]
// CHECK:STDOUT:   %specific_fn.loc22_16.1: <specific function> = specific_function %impl.elem0.loc22_16.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert.1(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.264]
// CHECK:STDOUT:   %bound_method.loc22_16.2: <bound method> = bound_method %int_1.loc22_16, %specific_fn.loc22_16.1 [concrete = constants.%bound_method.86b]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22_16: init %u1 = call %bound_method.loc22_16.2(%int_1.loc22_16) [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc22_16.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22_16 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc22_16.2: %u1 = converted %int_1.loc22_16, %.loc22_16.1 [concrete = constants.%int_1.5c2]
// CHECK:STDOUT:   %.loc22_16.3: ref %u1 = class_element_access %a.ref, element0
// CHECK:STDOUT:   %impl.elem0.loc22_16.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc22_16.3: <bound method> = bound_method %.loc22_16.2, %impl.elem0.loc22_16.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.aad]
// CHECK:STDOUT:   %specific_fn.loc22_16.2: <specific function> = specific_function %impl.elem0.loc22_16.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc22_16.4: <bound method> = bound_method %.loc22_16.2, %specific_fn.loc22_16.2 [concrete = constants.%bound_method.6e8]
// CHECK:STDOUT:   %.loc22_16.4: %u1 = acquire_value %.loc22_16.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc22: init bool = call %bound_method.loc22_16.4(%.loc22_16.2, %.loc22_16.4)
// CHECK:STDOUT:   %.loc22_16.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc22
// CHECK:STDOUT:   %.loc22_16.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc22, %.loc22_16.5
// CHECK:STDOUT:   if %.loc22_16.6 br !match.case.then.loc22 else br !match.case.else.loc22
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.then.loc22:
// CHECK:STDOUT:   %int_1.loc22_28: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc22_29: %.be9 = impl_witness_access constants.%ImplicitAs.impl_witness.196, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.d60]
// CHECK:STDOUT:   %bound_method.loc22_29.1: <bound method> = bound_method %int_1.loc22_28, %impl.elem0.loc22_29 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.f21]
// CHECK:STDOUT:   %specific_fn.loc22_29: <specific function> = specific_function %impl.elem0.loc22_29, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.dd9]
// CHECK:STDOUT:   %bound_method.loc22_29.2: <bound method> = bound_method %int_1.loc22_28, %specific_fn.loc22_29 [concrete = constants.%bound_method.121]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22_29: init %i32 = call %bound_method.loc22_29.2(%int_1.loc22_28) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc22_29: init %i32 = converted %int_1.loc22_28, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc22_29 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   return %.loc22_29
// CHECK:STDOUT:
// CHECK:STDOUT: !match.case.else.loc22:
// CHECK:STDOUT:   br !match.case.then.loc22
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_42.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_42.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_42.3(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_42.4(%self.param: ref %.ece) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_42.5(%self.param: ref %struct_type.discriminant.payload.023) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc19_42.6(%self.param: ref %Opt.90b) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Keep(constants.%T.d9f) {
// CHECK:STDOUT:   %T.patt.loc9_10.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc9_10.1 => constants.%T.d9f
// CHECK:STDOUT:   %Opt.loc9_26.1 => constants.%Opt.bb7ab0.1
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.491d5a.1
// CHECK:STDOUT:   %o.param_patt.loc9_19.2 => constants.%o.param_patt.8c8e59.1
// CHECK:STDOUT:   %o.patt.loc9_19.2 => constants.%o.patt.165402.1
// CHECK:STDOUT:   %.loc9_37.2 => constants.%.3091c8.1
// CHECK:STDOUT:   %return.param_patt.loc9_37.2 => constants.%return.param_patt.baa88c.1
// CHECK:STDOUT:   %return.patt.loc9_29.2 => constants.%return.patt.e19ed2.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Outer(constants.%U.d9f) {
// CHECK:STDOUT:   %U.patt.loc14_11.2 => constants.%U.patt.f66
// CHECK:STDOUT:   %U.loc14_11.1 => constants.%U.d9f
// CHECK:STDOUT:   %Opt.loc14_27.1 => constants.%Opt.bb7ab0.2
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.491d5a.2
// CHECK:STDOUT:   %o.param_patt.loc14_20.2 => constants.%o.param_patt.8c8e59.2
// CHECK:STDOUT:   %o.patt.loc14_20.2 => constants.%o.patt.165402.2
// CHECK:STDOUT:   %.loc14_38.2 => constants.%.3091c8.2
// CHECK:STDOUT:   %return.param_patt.loc14_38.2 => constants.%return.param_patt.baa88c.2
// CHECK:STDOUT:   %return.patt.loc14_30.2 => constants.%return.patt.e19ed2.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Keep(constants.%U.d9f) {
// CHECK:STDOUT:   %T.patt.loc9_10.2 => constants.%T.patt.f66
// CHECK:STDOUT:   %T.loc9_10.1 => constants.%U.d9f
// CHECK:STDOUT:   %Opt.loc9_26.1 => constants.%Opt.bb7ab0.2
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.491d5a.2
// CHECK:STDOUT:   %o.param_patt.loc9_19.2 => constants.%o.param_patt.8c8e59.2
// CHECK:STDOUT:   %o.patt.loc9_19.2 => constants.%o.patt.165402.2
// CHECK:STDOUT:   %.loc9_37.2 => constants.%.3091c8.2
// CHECK:STDOUT:   %return.param_patt.loc9_37.2 => constants.%return.param_patt.baa88c.2
// CHECK:STDOUT:   %return.patt.loc9_29.2 => constants.%return.patt.e19ed2.2
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%require_complete.d153e0.2
// CHECK:STDOUT:   %local.patt.loc10_12.2 => constants.%local.patt.950d9e.2
// CHECK:STDOUT:   %local.var_patt.loc10_3.2 => constants.%local.var_patt.f85fc7.2
// CHECK:STDOUT:   %Copy.lookup_impl_witness => constants.%Copy.lookup_impl_witness.9ca4bb.2
// CHECK:STDOUT:   %Copy.facet => constants.%Copy.facet.80b275.2
// CHECK:STDOUT:   %Copy.WithSelf.Op.type => constants.%Copy.WithSelf.Op.type.c57ec6.2
// CHECK:STDOUT:   %.loc10_23 => constants.%.831557.2
// CHECK:STDOUT:   %impl.elem0.loc10_23.2 => constants.%impl.elem0.a9e17c.2
// CHECK:STDOUT:   %specific_impl_fn.loc10_23.2 => constants.%specific_impl_fn.4c7439.2
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness => constants.%DestroyImpl.lookup_impl_witness.75334c.2
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness => constants.%SubobjectDestroy.lookup_impl_witness.4db85c.2
// CHECK:STDOUT:   %Destroy.facet.loc10_3.3 => constants.%Destroy.facet.a9ea06.2
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.8a6dd0.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Outer(constants.%i32) {
// CHECK:STDOUT:   %U.patt.loc14_11.2 => constants.%U.patt.f66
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
// CHECK:STDOUT:   %T.patt.loc9_10.2 => constants.%T.patt.f66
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
// CHECK:STDOUT:   %Copy.lookup_impl_witness => constants.%custom_witness.579
// CHECK:STDOUT:   %Copy.facet => constants.%Copy.facet.650
// CHECK:STDOUT:   %Copy.WithSelf.Op.type => constants.%Copy.WithSelf.Op.type.e88
// CHECK:STDOUT:   %.loc10_23 => constants.%.d97
// CHECK:STDOUT:   %impl.elem0.loc10_23.2 => constants.%Copy.WithSelf.Op.5ce
// CHECK:STDOUT:   %specific_impl_fn.loc10_23.2 => constants.%Copy.WithSelf.Op.5ce
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness => constants.%DestroyImpl.impl_witness.086
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness => constants.%custom_witness.d60edf.8
// CHECK:STDOUT:   %Destroy.facet.loc10_3.3 => constants.%Destroy.facet.ca0
// CHECK:STDOUT:   %SelfDestruct.specific_fn.2 => constants.%SelfDestruct.specific_fn.e49
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- adapter_payload.carbon = $adapter_payload
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %A: type = class_type @A [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.724: <witness> = impl_witness @A.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %T.d9f: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Opt.type: type = parameterized_class_name_type @Opt [concrete]
// CHECK:STDOUT:   %Opt.generic: %Opt.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %struct_type.discriminant: type = struct_type {.discriminant: %u1} [concrete]
// CHECK:STDOUT:   %Opt.Some.type.949: type = fn_type @Opt.Some, @Opt(%T.d9f) [symbolic]
// CHECK:STDOUT:   %Opt.Some.727: %Opt.Some.type.949 = struct_value () [symbolic]
// CHECK:STDOUT:   %u1.builtin: type = int_type unsigned, %int_1.5b8 [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.aa2: type = facet_type <@ImplicitAs, @ImplicitAs(%u1)> [concrete]
// CHECK:STDOUT:   %To.586: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.bab: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.7d7, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.aa2 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.bab) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.d2c: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u1, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.771: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.d2c, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.b55 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %bound_method.ba0: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.116: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.028: %UInt.as.Copy.impl.Op.type.116 = struct_value () [concrete]
// CHECK:STDOUT:   %Keep.type: type = fn_type @Keep [concrete]
// CHECK:STDOUT:   %Keep: %Keep.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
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
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc17_1.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.3: %SubobjectDestroy.WithSelf.Op.type.2cb159.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %Opt.Some.type.175: type = fn_type @Opt.Some, @Opt(%A) [concrete]
// CHECK:STDOUT:   %Opt.Some.1da: %Opt.Some.type.175 = struct_value () [concrete]
// CHECK:STDOUT:   %uninit.1c6: %.9ee = uninitialized_value [concrete]
// CHECK:STDOUT:   %Opt.val.498: %Opt.37a = struct_value (%int_1.5c2, %uninit.1c6) [concrete]
// CHECK:STDOUT:   %c.patt: %pattern_type.090 = ref_binding_pattern c [concrete]
// CHECK:STDOUT:   %c.var_patt: %pattern_type.090 = var_pattern %c.patt [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.2ae: type = fn_type @Copy.WithSelf.Op.loc26 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.5ce: %Copy.WithSelf.Op.type.2ae = struct_value () [concrete]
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
// CHECK:STDOUT:   %Opt.Some.specific_fn: <specific function> = specific_function %Opt.Some.1da, @Opt.Some(%A) [concrete]
// CHECK:STDOUT:   %custom_witness.579: <witness> = custom_witness (%Copy.WithSelf.Op.5ce), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.fe2: %Copy.type = facet_value %Opt.37a, (%custom_witness.579) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.246: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.fe2) [concrete]
// CHECK:STDOUT:   %.bc5: type = fn_type_with_self_type %Copy.WithSelf.Op.type.246, %Copy.facet.fe2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.bound: <bound method> = bound_method %Opt.val.498, %Copy.WithSelf.Op.5ce [concrete]
// CHECK:STDOUT:   %Destroy.facet.c5a: %Destroy.type = facet_value %A, (%DestroyImpl.impl_witness.724, %custom_witness.d60edf.3) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.7: type = fn_type @SubobjectDestroy.WithSelf.Op.loc26_3.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.7: %SubobjectDestroy.WithSelf.Op.type.2cb159.7 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.7: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.7), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.efc: %SubobjectDestroy.type = facet_value %.9ee, (%custom_witness.d60edf.7) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.370: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.efc) [concrete]
// CHECK:STDOUT:   %Destroy.facet.598: %Destroy.type = facet_value %.9ee, (%DestroyImpl.impl_witness.370, %custom_witness.d60edf.7) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc26_3.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.f01: %SubobjectDestroy.type = facet_value %Opt.37a, (%custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.ca1: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f01) [concrete]
// CHECK:STDOUT:   %Destroy.facet.ea1: %Destroy.type = facet_value %Opt.37a, (%DestroyImpl.impl_witness.ca1, %custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT:   %o.param_patt.3ed: %pattern_type.090 = value_param_pattern [concrete]
// CHECK:STDOUT:   %o.patt.fb7: %pattern_type.090 = wrapper_binding_pattern o, %o.param_patt.3ed [concrete]
// CHECK:STDOUT:   %ThroughGeneric.type: type = fn_type @ThroughGeneric [concrete]
// CHECK:STDOUT:   %ThroughGeneric: %ThroughGeneric.type = struct_value () [concrete]
// CHECK:STDOUT:   %Keep.specific_fn: <specific function> = specific_function %Keep, @Keep(%A) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %Opt.Some.decl: @Opt.%Opt.Some.type (%Opt.Some.type.949) = fn_decl @Opt.Some [symbolic = @Opt.%Opt.Some (constants.%Opt.Some.727)] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Concrete.decl: %Concrete.type = fn_decl @Concrete [concrete = constants.%Concrete] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.090 = out_param_pattern [concrete = constants.%return.param_patt.033]
// CHECK:STDOUT:     %return.patt: %pattern_type.090 = return_slot_pattern %return.param_patt, %Opt.loc25 [concrete = constants.%return.patt.752]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Opt.ref.loc25: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:     %A.ref.loc25: type = name_ref A, file.%A.decl [concrete = constants.%A]
// CHECK:STDOUT:     %Opt.loc25: type = class_type @Opt, @Opt(constants.%A) [concrete = constants.%Opt.37a]
// CHECK:STDOUT:     %.loc25_23.2: Core.Form = init_form %Opt.loc25 [concrete = constants.%.c81]
// CHECK:STDOUT:     %return.param: ref %Opt.37a = out_param call_param0
// CHECK:STDOUT:     %return: ref %Opt.37a = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ThroughGeneric.decl: %ThroughGeneric.type = fn_decl @ThroughGeneric [concrete = constants.%ThroughGeneric] {
// CHECK:STDOUT:     %o.param_patt: %pattern_type.090 = value_param_pattern [concrete = constants.%o.param_patt.3ed]
// CHECK:STDOUT:     %o.patt: %pattern_type.090 = wrapper_binding_pattern o, %o.param_patt [concrete = constants.%o.patt.fb7]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.090 = out_param_pattern [concrete = constants.%return.param_patt.033]
// CHECK:STDOUT:     %return.patt: %pattern_type.090 = return_slot_pattern %return.param_patt, %Opt.loc30_38 [concrete = constants.%return.patt.752]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Opt.ref.loc30_33: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:     %A.ref.loc30_37: type = name_ref A, file.%A.decl [concrete = constants.%A]
// CHECK:STDOUT:     %Opt.loc30_38: type = class_type @Opt, @Opt(constants.%A) [concrete = constants.%Opt.37a]
// CHECK:STDOUT:     %.loc30_38.2: Core.Form = init_form %Opt.loc30_38 [concrete = constants.%.c81]
// CHECK:STDOUT:     %o.param: %Opt.37a = value_param call_param0
// CHECK:STDOUT:     %.loc30_27: type = splice_block %Opt.loc30_27 [concrete = constants.%Opt.37a] {
// CHECK:STDOUT:       %Opt.ref.loc30_22: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:       %A.ref.loc30_26: type = name_ref A, file.%A.decl [concrete = constants.%A]
// CHECK:STDOUT:       %Opt.loc30_27: type = class_type @Opt, @Opt(constants.%A) [concrete = constants.%Opt.37a]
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
// CHECK:STDOUT:   %Opt.ref.loc26_19: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:   %A.ref.loc26_23: type = name_ref A, file.%A.decl [concrete = constants.%A]
// CHECK:STDOUT:   %Opt.loc26_24: type = class_type @Opt, @Opt(constants.%A) [concrete = constants.%Opt.37a]
// CHECK:STDOUT:   %.loc26_25.1: %Opt.37a = specific_constant @Opt.%None, @Opt(constants.%A) [concrete = constants.%Opt.val.498]
// CHECK:STDOUT:   %None.ref: %Opt.37a = name_ref None, %.loc26_25.1 [concrete = constants.%Opt.val.498]
// CHECK:STDOUT:   %.loc26_25.2: Core.Form = init_form constants.%Opt.37a [concrete = constants.%.c81]
// CHECK:STDOUT:   %impl.elem0.loc26: %.bc5 = impl_witness_access constants.%custom_witness.579, element0 [concrete = constants.%Copy.WithSelf.Op.5ce]
// CHECK:STDOUT:   %bound_method.loc26: <bound method> = bound_method %None.ref, %impl.elem0.loc26 [concrete = constants.%Copy.WithSelf.Op.bound]
// CHECK:STDOUT:   %.loc26_3.1: ref %Opt.37a = splice_block %c.var {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call.loc26: init %Opt.37a to %.loc26_3.1 = call %bound_method.loc26(%None.ref)
// CHECK:STDOUT:   assign %c.var, %Copy.WithSelf.Op.call.loc26
// CHECK:STDOUT:   %.loc26_15: type = splice_block %Opt.loc26_15 [concrete = constants.%Opt.37a] {
// CHECK:STDOUT:     %Opt.ref.loc26_10: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:     %A.ref.loc26_14: type = name_ref A, file.%A.decl [concrete = constants.%A]
// CHECK:STDOUT:     %Opt.loc26_15: type = class_type @Opt, @Opt(constants.%A) [concrete = constants.%Opt.37a]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %c: ref %Opt.37a = wrapper_binding c, %c.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %c.patt: %pattern_type.090 = ref_binding_pattern c [concrete = constants.%c.patt]
// CHECK:STDOUT:     %c.var_patt: %pattern_type.090 = var_pattern %c.patt [concrete = constants.%c.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %c.ref: ref %Opt.37a = name_ref c, %c
// CHECK:STDOUT:   %.loc27: %Opt.37a = acquire_value %c.ref
// CHECK:STDOUT:   %impl.elem0.loc27: %.bc5 = impl_witness_access constants.%custom_witness.579, element0 [concrete = constants.%Copy.WithSelf.Op.5ce]
// CHECK:STDOUT:   %bound_method.loc27: <bound method> = bound_method %.loc27, %impl.elem0.loc27
// CHECK:STDOUT:   %.loc25_23.1: ref %Opt.37a = splice_block %return.param {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call.loc27: init %Opt.37a to %.loc25_23.1 = call %bound_method.loc27(%.loc27)
// CHECK:STDOUT:   %Destroy.facet.loc26_3.1: %Destroy.type = facet_value constants.%Opt.37a, (constants.%DestroyImpl.impl_witness.ca1, constants.%custom_witness.d60edf.9) [concrete = constants.%Destroy.facet.ea1]
// CHECK:STDOUT:   %.loc26_3.2: %Destroy.type = converted constants.%Opt.37a, %Destroy.facet.loc26_3.1 [concrete = constants.%Destroy.facet.ea1]
// CHECK:STDOUT:   %Destroy.facet.loc26_3.2: %Destroy.type = facet_value constants.%Opt.37a, (constants.%DestroyImpl.impl_witness.ca1, constants.%custom_witness.d60edf.9) [concrete = constants.%Destroy.facet.ea1]
// CHECK:STDOUT:   %.loc26_3.3: %Destroy.type = converted constants.%Opt.37a, %Destroy.facet.loc26_3.2 [concrete = constants.%Destroy.facet.ea1]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%c.var)
// CHECK:STDOUT:   return %Copy.WithSelf.Op.call.loc27 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Copy.WithSelf.Op.loc26(%self.param: %Opt.37a) -> out %return.param: %Opt.37a {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc26_25.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc26_25.1: <bound method> = bound_method %int_0, %impl.elem0.loc26_25.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:   %specific_fn.loc26_25.1: <specific function> = specific_function %impl.elem0.loc26_25.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc26_25.2: <bound method> = bound_method %int_0, %specific_fn.loc26_25.1 [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc26_25.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc26_25.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc26_25.2: %u1 = converted %int_0, %.loc26_25.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc26_25.3: ref %u1 = class_element_access %self.param, element0
// CHECK:STDOUT:   %impl.elem0.loc26_25.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc26_25.3: <bound method> = bound_method %.loc26_25.2, %impl.elem0.loc26_25.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc26_25.2: <specific function> = specific_function %impl.elem0.loc26_25.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc26_25.4: <bound method> = bound_method %.loc26_25.2, %specific_fn.loc26_25.2 [concrete = constants.%bound_method.c5d]
// CHECK:STDOUT:   %.loc26_25.4: %u1 = acquire_value %.loc26_25.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc26_25.4(%.loc26_25.2, %.loc26_25.4)
// CHECK:STDOUT:   %.loc26_25.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc26_25.6: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc26_25.5
// CHECK:STDOUT:   if %.loc26_25.6 br !.loc26_25.1 else br !.loc26_25.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc26_25.1:
// CHECK:STDOUT:   %.loc26_25.7: ref %.9ee = class_element_access %self.param, element1
// CHECK:STDOUT:   %.loc26_25.8: ref %tuple.type.571 = class_element_access %.loc26_25.7, element0
// CHECK:STDOUT:   %tuple.elem0: ref %A = tuple_access %.loc26_25.8, element0
// CHECK:STDOUT:   %.loc26_25.9: %Opt.Some.type.175 = specific_constant generated.%Opt.Some.decl, @Opt(constants.%A) [concrete = constants.%Opt.Some.1da]
// CHECK:STDOUT:   %Some.ref: %Opt.Some.type.175 = name_ref Some, %.loc26_25.9 [concrete = constants.%Opt.Some.1da]
// CHECK:STDOUT:   %Opt.Some.specific_fn: <specific function> = specific_function %Some.ref, @Opt.Some(constants.%A) [concrete = constants.%Opt.Some.specific_fn]
// CHECK:STDOUT:   %.loc26_25.10: ref %Opt.37a = splice_block %return.param {}
// CHECK:STDOUT:   %.loc26_25.11: %A = acquire_value %tuple.elem0
// CHECK:STDOUT:   %Opt.Some.call: init %Opt.37a to %.loc26_25.10 = call %Opt.Some.specific_fn(%.loc26_25.11)
// CHECK:STDOUT:   return %Opt.Some.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc26_25.2:
// CHECK:STDOUT:   %.loc26_25.12: ref %u1 = class_element_access %self.param, element0
// CHECK:STDOUT:   %.loc26_25.13: %struct_type.discriminant = struct_literal (%.loc26_25.12)
// CHECK:STDOUT:   %.loc26_25.14: %u1 = acquire_value %.loc26_25.12
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.bound: <bound method> = bound_method %.loc26_25.14, constants.%UInt.as.Copy.impl.Op.028
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %bound_method.loc26_25.5: <bound method> = bound_method %.loc26_25.14, %UInt.as.Copy.impl.Op.specific_fn
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.call: init %u1 = call %bound_method.loc26_25.5(%.loc26_25.14)
// CHECK:STDOUT:   %.loc26_25.15: ref %u1 = class_element_access %return.param, element0
// CHECK:STDOUT:   %.loc26_25.16: init %u1 to %.loc26_25.15 = in_place_init %UInt.as.Copy.impl.Op.call
// CHECK:STDOUT:   %.loc26_25.17: ref %.9ee = class_element_access %return.param, element1
// CHECK:STDOUT:   %uninit: %.9ee = uninitialized_value [concrete = constants.%uninit.1c6]
// CHECK:STDOUT:   %.loc26_25.18: init %.9ee to %.loc26_25.17 = in_place_init %uninit [concrete = constants.%uninit.1c6]
// CHECK:STDOUT:   %.loc26_25.19: init %Opt.37a to %return.param = class_init (%.loc26_25.16, %.loc26_25.18)
// CHECK:STDOUT:   %.loc26_25.20: init %Opt.37a = converted %.loc26_25.13, %.loc26_25.19
// CHECK:STDOUT:   return %.loc26_25.20 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc26_3.1(%self.param: ref %u1.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc26_3.2(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc26_3.3(%self.param: ref %tuple.type.571) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %A = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc26_3.1: %Destroy.type = facet_value constants.%A, (constants.%DestroyImpl.impl_witness.724, constants.%custom_witness.d60edf.3) [concrete = constants.%Destroy.facet.c5a]
// CHECK:STDOUT:   %.loc26_3.1: %Destroy.type = converted constants.%A, %Destroy.facet.loc26_3.1 [concrete = constants.%Destroy.facet.c5a]
// CHECK:STDOUT:   %Destroy.facet.loc26_3.2: %Destroy.type = facet_value constants.%A, (constants.%DestroyImpl.impl_witness.724, constants.%custom_witness.d60edf.3) [concrete = constants.%Destroy.facet.c5a]
// CHECK:STDOUT:   %.loc26_3.2: %Destroy.type = converted constants.%A, %Destroy.facet.loc26_3.2 [concrete = constants.%Destroy.facet.c5a]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc26_3.4(%self.param: ref %.9ee) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc26_3.5(%self.param: ref %struct_type.discriminant.payload.649) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc26_3.1: ref %.9ee = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc26_3.1: %Destroy.type = facet_value constants.%.9ee, (constants.%DestroyImpl.impl_witness.370, constants.%custom_witness.d60edf.7) [concrete = constants.%Destroy.facet.598]
// CHECK:STDOUT:   %.loc26_3.2: %Destroy.type = converted constants.%.9ee, %Destroy.facet.loc26_3.1 [concrete = constants.%Destroy.facet.598]
// CHECK:STDOUT:   %Destroy.facet.loc26_3.2: %Destroy.type = facet_value constants.%.9ee, (constants.%DestroyImpl.impl_witness.370, constants.%custom_witness.d60edf.7) [concrete = constants.%Destroy.facet.598]
// CHECK:STDOUT:   %.loc26_3.3: %Destroy.type = converted constants.%.9ee, %Destroy.facet.loc26_3.2 [concrete = constants.%Destroy.facet.598]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc26_3.1)
// CHECK:STDOUT:   %.loc26_3.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc26_3.6(%self.param: ref %Opt.37a) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc26_3.1: %.771 = impl_witness_access constants.%ImplicitAs.impl_witness.bab, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.3c5]
// CHECK:STDOUT:   %bound_method.loc26_3.1: <bound method> = bound_method %int_0, %impl.elem0.loc26_3.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.43a]
// CHECK:STDOUT:   %specific_fn.loc26_3.1: <specific function> = specific_function %impl.elem0.loc26_3.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_1.5b8) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc26_3.2: <bound method> = bound_method %int_0, %specific_fn.loc26_3.1 [concrete = constants.%bound_method.ba0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u1 = call %bound_method.loc26_3.2(%int_0) [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc26_3.1: %u1 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc26_3.2: %u1 = converted %int_0, %.loc26_3.1 [concrete = constants.%int_0.97a]
// CHECK:STDOUT:   %.loc26_3.3: ref %u1 = class_element_access %self.param, element0
// CHECK:STDOUT:   %impl.elem0.loc26_3.2: %.b6b = impl_witness_access constants.%EqWith.impl_witness.356, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.310]
// CHECK:STDOUT:   %bound_method.loc26_3.3: <bound method> = bound_method %.loc26_3.2, %impl.elem0.loc26_3.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound]
// CHECK:STDOUT:   %specific_fn.loc26_3.2: <specific function> = specific_function %impl.elem0.loc26_3.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_1.5b8, constants.%int_1.5b8) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.c9f]
// CHECK:STDOUT:   %bound_method.loc26_3.4: <bound method> = bound_method %.loc26_3.2, %specific_fn.loc26_3.2 [concrete = constants.%bound_method.c5d]
// CHECK:STDOUT:   %.loc26_3.4: %u1 = acquire_value %.loc26_3.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc26_3.4(%.loc26_3.2, %.loc26_3.4)
// CHECK:STDOUT:   %.loc26_3.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call
// CHECK:STDOUT:   %.loc26_3.6: bool = converted %UInt.as.EqWith.impl.Equal.call, %.loc26_3.5
// CHECK:STDOUT:   if %.loc26_3.6 br !.loc26_3.1 else br !.loc26_3.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc26_3.1:
// CHECK:STDOUT:   %.loc26_3.7: ref %.9ee = class_element_access %self.param, element1
// CHECK:STDOUT:   %.loc26_3.8: ref %tuple.type.571 = class_element_access %.loc26_3.7, element0
// CHECK:STDOUT:   %tuple.elem0: ref %A = tuple_access %.loc26_3.8, element0
// CHECK:STDOUT:   %Destroy.facet.loc26_3.1: %Destroy.type = facet_value constants.%A, (constants.%DestroyImpl.impl_witness.724, constants.%custom_witness.d60edf.3) [concrete = constants.%Destroy.facet.c5a]
// CHECK:STDOUT:   %.loc26_3.9: %Destroy.type = converted constants.%A, %Destroy.facet.loc26_3.1 [concrete = constants.%Destroy.facet.c5a]
// CHECK:STDOUT:   %Destroy.facet.loc26_3.2: %Destroy.type = facet_value constants.%A, (constants.%DestroyImpl.impl_witness.724, constants.%custom_witness.d60edf.3) [concrete = constants.%Destroy.facet.c5a]
// CHECK:STDOUT:   %.loc26_3.10: %Destroy.type = converted constants.%A, %Destroy.facet.loc26_3.2 [concrete = constants.%Destroy.facet.c5a]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc26_3.2:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @ThroughGeneric(%o.param: %Opt.37a) -> out %return.param: %Opt.37a {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Keep.ref: %Keep.type = name_ref Keep, file.%Keep.decl [concrete = constants.%Keep]
// CHECK:STDOUT:   %o.ref: %Opt.37a = name_ref o, %o
// CHECK:STDOUT:   %Keep.specific_fn: <specific function> = specific_function %Keep.ref, @Keep(constants.%A) [concrete = constants.%Keep.specific_fn]
// CHECK:STDOUT:   %.loc30_38.1: ref %Opt.37a = splice_block %return.param {}
// CHECK:STDOUT:   %Keep.call: init %Opt.37a to %.loc30_38.1 = call %Keep.specific_fn(%o.ref)
// CHECK:STDOUT:   return %Keep.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
