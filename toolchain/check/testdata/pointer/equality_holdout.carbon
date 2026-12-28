// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/pointer/equality_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/pointer/equality_holdout.carbon

// --- generic.carbon

library "[[@TEST_NAME]]";

fn Same[T: type](p: T*, q: T*) -> bool { return p == q; }

// --- owner.carbon

library "[[@TEST_NAME]]";

class C {
  var v: i32;
}

impl C* as Core.EqWith(C*) {
  fn Equal(self, other: C*) -> bool { return self->v == other->v; }
  fn NotEqual(self, other: C*) -> bool { return self->v != other->v; }
}

class D {
  var v: i32;
}

// --- use.carbon

library "[[@TEST_NAME]]";

import library "generic";
import library "owner";

//@dump-sem-ir-begin
fn DirectC(p: C*, q: C*) -> bool { return p == q; }
fn DirectD(p: D*, q: D*) -> bool { return p == q; }
fn GenericC(p: C*, q: C*) -> bool { return Same(p, q); }
fn GenericD(p: D*, q: D*) -> bool { return Same(p, q); }
fn OptionalC(a: Core.Optional(C*), b: Core.Optional(C*)) -> bool {
  return a == b;
}
fn TupleOfPointers(a: (i32*, D*), b: (i32*, D*)) -> bool { return a == b; }
//@dump-sem-ir-end

// --- fail_error_operand.carbon

library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_error_operand.carbon:[[@LINE+13]]:9
// CHECK:STDERR: ->     │ fn F(p: Undeclared*, q: Undeclared*) -> bool { return p == q; }
// CHECK:STDERR:        ·         ━━━━━┳━━━━
// CHECK:STDERR:        ·              ┗━━┫ error: name `Undeclared` not found [NameNotFound]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_error_operand.carbon:[[@LINE+7]]:25
// CHECK:STDERR: ->     │ fn F(p: Undeclared*, q: Undeclared*) -> bool { return p == q; }
// CHECK:STDERR:        ·                         ━━━━━┳━━━━
// CHECK:STDERR:        ·                              ┗━━┫ error: name `Undeclared` not found
// CHECK:STDERR:        ·                                 ┃        [NameNotFound]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(p: Undeclared*, q: Undeclared*) -> bool { return p == q; }
// CHECK:STDERR:        ╭─┤ fail_error_operand.carbon:[[@LINE+7]]:37
// CHECK:STDERR: ->     │ fn G(p: i32*) -> bool { return p == Undeclared; }
// CHECK:STDERR:        ·                                     ━━━━━┳━━━━
// CHECK:STDERR:        ·                                          ┗━━┫ error: name `Undeclared` not found
// CHECK:STDERR:        ·                                             ┃        [NameNotFound]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn G(p: i32*) -> bool { return p == Undeclared; }

// --- fail_pointer_with_optional.carbon

library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_pointer_with_optional.carbon:[[@LINE+10]]:56
// CHECK:STDERR: ->     │ fn H(p: i32*, o: Core.Optional(i32*)) -> bool { return p == o; }
// CHECK:STDERR:        ·                                                        ━━━┳━━
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: cannot access member of interface
// CHECK:STDERR:        · ┃        `Core.EqWith(Core.Optional(i32* as Core.OptionalStorage))` in type
// CHECK:STDERR:        · ┃        `i32*` that does not implement that interface
// CHECK:STDERR:        · ┃        [MissingImplInMemberAccess]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn H(p: i32*, o: Core.Optional(i32*)) -> bool { return p == o; }

// CHECK:STDOUT: --- use.carbon = $use
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %ptr.6b6: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %pattern_type.fcb: type = pattern_type %ptr.6b6 [concrete]
// CHECK:STDOUT:   %p.param_patt.9b8: %pattern_type.fcb = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt.ffd: %pattern_type.fcb = wrapper_binding_pattern p, %p.param_patt.9b8 [concrete]
// CHECK:STDOUT:   %q.param_patt.1a6: %pattern_type.fcb = value_param_pattern [concrete]
// CHECK:STDOUT:   %q.patt.855: %pattern_type.fcb = wrapper_binding_pattern q, %q.param_patt.1a6 [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %DirectC.type: type = fn_type @DirectC [concrete]
// CHECK:STDOUT:   %DirectC: %DirectC.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.f77: type = generic_interface_type @EqWith [concrete]
// CHECK:STDOUT:   %EqWith.generic: %EqWith.type.f77 = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.ab7: type = facet_type <@EqWith, @EqWith(%ptr.6b6)> [concrete]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %ptr.e8f: type = ptr_type %T.67d [symbolic]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.type.a0b: type = fn_type @ptr.as.EqWith.impl.Equal.1, @ptr.as.EqWith.impl.acd(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.da1: %ptr.as.EqWith.impl.Equal.type.a0b = struct_value () [symbolic]
// CHECK:STDOUT:   %arity: Core.IntLiteral = symbolic_binding <pack arity>, 0 [symbolic]
// CHECK:STDOUT:   %Eq.type: type = facet_type <@Eq> [concrete]
// CHECK:STDOUT:   %pack_type.c26: type = pack_type %Eq.type, %arity [symbolic]
// CHECK:STDOUT:   %T.ab6: %pack_type.c26 = symbolic_binding T, 1 [symbolic]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.type.a5c: type = fn_type @tuple.type.as.EqWith.impl.Equal, @tuple.type.as.EqWith.impl(%arity, %T.ab6) [symbolic]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.6b0: %tuple.type.as.EqWith.impl.Equal.type.a5c = struct_value () [symbolic]
// CHECK:STDOUT:   %EqWith.impl_witness.daf: <witness> = impl_witness imports.%EqWith.impl_witness_table.85c [concrete]
// CHECK:STDOUT:   %EqWith.facet.5ed: %EqWith.type.ab7 = facet_value %ptr.6b6, (%EqWith.impl_witness.daf) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.2e2: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%ptr.6b6, %EqWith.facet.5ed) [concrete]
// CHECK:STDOUT:   %.d0e: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.2e2, %EqWith.facet.5ed [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.type.0e1: type = fn_type @ptr.as.EqWith.impl.Equal.2 [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.dde: %ptr.as.EqWith.impl.Equal.type.0e1 = struct_value () [concrete]
// CHECK:STDOUT:   %D: type = class_type @D [concrete]
// CHECK:STDOUT:   %ptr.d57: type = ptr_type %D [concrete]
// CHECK:STDOUT:   %pattern_type.02f: type = pattern_type %ptr.d57 [concrete]
// CHECK:STDOUT:   %p.param_patt.aa2: %pattern_type.02f = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt.1d1: %pattern_type.02f = wrapper_binding_pattern p, %p.param_patt.aa2 [concrete]
// CHECK:STDOUT:   %q.param_patt.9f7: %pattern_type.02f = value_param_pattern [concrete]
// CHECK:STDOUT:   %q.patt.2f1: %pattern_type.02f = wrapper_binding_pattern q, %q.param_patt.9f7 [concrete]
// CHECK:STDOUT:   %DirectD.type: type = fn_type @DirectD [concrete]
// CHECK:STDOUT:   %DirectD: %DirectD.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.493: type = facet_type <@EqWith, @EqWith(%ptr.d57)> [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.b0b: <witness> = impl_witness imports.%EqWith.impl_witness_table.afd, @ptr.as.EqWith.impl.acd(%D) [concrete]
// CHECK:STDOUT:   %EqWith.facet.a0c: %EqWith.type.493 = facet_value %ptr.d57, (%EqWith.impl_witness.b0b) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.88e: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%ptr.d57, %EqWith.facet.a0c) [concrete]
// CHECK:STDOUT:   %.d1d: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.88e, %EqWith.facet.a0c [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.type.156: type = fn_type @ptr.as.EqWith.impl.Equal.1, @ptr.as.EqWith.impl.acd(%D) [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.c93: %ptr.as.EqWith.impl.Equal.type.156 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.specific_fn.f60: <specific function> = specific_function %ptr.as.EqWith.impl.Equal.c93, @ptr.as.EqWith.impl.Equal.1(%D) [concrete]
// CHECK:STDOUT:   %GenericC.type: type = fn_type @GenericC [concrete]
// CHECK:STDOUT:   %GenericC: %GenericC.type = struct_value () [concrete]
// CHECK:STDOUT:   %Same.type: type = fn_type @Same [concrete]
// CHECK:STDOUT:   %Same: %Same.type = struct_value () [concrete]
// CHECK:STDOUT:   %Same.specific_fn.b39: <specific function> = specific_function %Same, @Same(%C) [concrete]
// CHECK:STDOUT:   %GenericD.type: type = fn_type @GenericD [concrete]
// CHECK:STDOUT:   %GenericD: %GenericD.type = struct_value () [concrete]
// CHECK:STDOUT:   %Same.specific_fn.b0b: <specific function> = specific_function %Same, @Same(%D) [concrete]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %OptionalStorage.type: type = facet_type <@OptionalStorage> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.61e: <witness> = lookup_impl_witness %ptr.e8f, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.18b: <witness> = lookup_impl_witness %ptr.e8f, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.f86: %Destroy.type = facet_value %ptr.e8f, (%SubobjectDestroy.lookup_impl_witness.61e, %DestroyImpl.lookup_impl_witness.18b) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.3ba: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.f86) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Get.type.105: type = fn_type @ptr.as.OptionalStorage.impl.Get, @ptr.as.OptionalStorage.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Get.582: %ptr.as.OptionalStorage.impl.Get.type.105 = struct_value () [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Has.type.8ee: type = fn_type @ptr.as.OptionalStorage.impl.Has, @ptr.as.OptionalStorage.impl(%T.67d) [symbolic]
// CHECK:STDOUT:   %ptr.as.OptionalStorage.impl.Has.440: %ptr.as.OptionalStorage.impl.Has.type.8ee = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.4d5: <witness> = lookup_impl_witness %MaybeUnformed.3ba, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.43d: <witness> = lookup_impl_witness %MaybeUnformed.3ba, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.06d: %Destroy.type = facet_value %MaybeUnformed.3ba, (%SubobjectDestroy.lookup_impl_witness.4d5, %DestroyImpl.lookup_impl_witness.43d) [symbolic]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.846: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.495: %T.as_type.as.DestroyImpl.impl.Op.type.846 = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.1: type = fn_type @SubobjectDestroy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.1: %SubobjectDestroy.WithSelf.Op.type.2cb159.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.f38: %SubobjectDestroy.type = facet_value %ptr.6b6, (%custom_witness.d60edf.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6ad: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.c18, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.f38) [concrete]
// CHECK:STDOUT:   %OptionalStorage.impl_witness.c1b: <witness> = impl_witness imports.%OptionalStorage.impl_witness_table.224, @ptr.as.OptionalStorage.impl(%C) [concrete]
// CHECK:STDOUT:   %OptionalStorage.facet.aac: %OptionalStorage.type = facet_value %ptr.6b6, (%OptionalStorage.impl_witness.c1b) [concrete]
// CHECK:STDOUT:   %Optional.6d8: type = class_type @Optional, @Optional(%OptionalStorage.facet.aac) [concrete]
// CHECK:STDOUT:   %pattern_type.85d: type = pattern_type %Optional.6d8 [concrete]
// CHECK:STDOUT:   %a.param_patt.508: %pattern_type.85d = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.01f: %pattern_type.85d = wrapper_binding_pattern a, %a.param_patt.508 [concrete]
// CHECK:STDOUT:   %b.param_patt.ceb: %pattern_type.85d = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.739: %pattern_type.85d = wrapper_binding_pattern b, %b.param_patt.ceb [concrete]
// CHECK:STDOUT:   %OptionalC.type: type = fn_type @OptionalC [concrete]
// CHECK:STDOUT:   %OptionalC: %OptionalC.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.7b9: type = facet_type <@EqWith, @EqWith(%Optional.6d8)> [concrete]
// CHECK:STDOUT:   %facet_type.585: type = facet_type <@OptionalStorage & @Eq & @Destroy> [concrete]
// CHECK:STDOUT:   %T.809: %facet_type.585 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.79e: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%T.809) [symbolic]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.aaa: %Optional.as.EqWith.impl.Equal.type.79e = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_value.73c: %facet_type.585 = facet_value %ptr.6b6, (%EqWith.impl_witness.daf, %OptionalStorage.impl_witness.c1b, %custom_witness.d60edf.1, %DestroyImpl.impl_witness.6ad) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.99f: <witness> = impl_witness imports.%EqWith.impl_witness_table.cab, @Optional.as.EqWith.impl(%facet_value.73c) [concrete]
// CHECK:STDOUT:   %EqWith.facet.646: %EqWith.type.7b9 = facet_value %Optional.6d8, (%EqWith.impl_witness.99f) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.b47: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%Optional.6d8, %EqWith.facet.646) [concrete]
// CHECK:STDOUT:   %.a69: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.b47, %EqWith.facet.646 [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.type.b2d: type = fn_type @Optional.as.EqWith.impl.Equal, @Optional.as.EqWith.impl(%facet_value.73c) [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.be9: %Optional.as.EqWith.impl.Equal.type.b2d = struct_value () [concrete]
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %Optional.as.EqWith.impl.Equal.be9, @Optional.as.EqWith.impl.Equal(%facet_value.73c) [concrete]
// CHECK:STDOUT:   %ptr.a17: type = ptr_type %i32 [concrete]
// CHECK:STDOUT:   %tuple.type.315: type = tuple_type (type, type) [concrete]
// CHECK:STDOUT:   %tuple.413: %tuple.type.315 = tuple_value (%ptr.a17, %ptr.d57) [concrete]
// CHECK:STDOUT:   %tuple.type.ab0: type = tuple_type (%ptr.a17, %ptr.d57) [concrete]
// CHECK:STDOUT:   %pattern_type.4d9: type = pattern_type %tuple.type.ab0 [concrete]
// CHECK:STDOUT:   %a.param_patt.11e: %pattern_type.4d9 = value_param_pattern [concrete]
// CHECK:STDOUT:   %a.patt.7ea: %pattern_type.4d9 = wrapper_binding_pattern a, %a.param_patt.11e [concrete]
// CHECK:STDOUT:   %b.param_patt.7ed: %pattern_type.4d9 = value_param_pattern [concrete]
// CHECK:STDOUT:   %b.patt.f36: %pattern_type.4d9 = wrapper_binding_pattern b, %b.param_patt.7ed [concrete]
// CHECK:STDOUT:   %TupleOfPointers.type: type = fn_type @TupleOfPointers [concrete]
// CHECK:STDOUT:   %TupleOfPointers: %TupleOfPointers.type = struct_value () [concrete]
// CHECK:STDOUT:   %EqWith.type.56f: type = facet_type <@EqWith, @EqWith(%tuple.type.ab0)> [concrete]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %pack_type.b7f: type = pack_type type, %int_2 [concrete]
// CHECK:STDOUT:   %.d97: %pack_type.b7f = pack_value (%ptr.a17, %ptr.d57) [concrete]
// CHECK:STDOUT:   %pack_type.10a: type = pack_type %Eq.type, %int_2 [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.d47: <witness> = impl_witness imports.%EqWith.impl_witness_table.afd, @ptr.as.EqWith.impl.acd(%i32) [concrete]
// CHECK:STDOUT:   %Eq.facet.8b4: %Eq.type = facet_value %ptr.a17, (%EqWith.impl_witness.d47) [concrete]
// CHECK:STDOUT:   %Eq.facet.d9c: %Eq.type = facet_value %ptr.d57, (%EqWith.impl_witness.b0b) [concrete]
// CHECK:STDOUT:   %.5c9: %pack_type.10a = pack_value (%Eq.facet.8b4, %Eq.facet.d9c) [concrete]
// CHECK:STDOUT:   %EqWith.impl_witness.ea5: <witness> = impl_witness imports.%EqWith.impl_witness_table.410, @tuple.type.as.EqWith.impl(%int_2, %.5c9) [concrete]
// CHECK:STDOUT:   %EqWith.facet.11d: %EqWith.type.56f = facet_value %tuple.type.ab0, (%EqWith.impl_witness.ea5) [concrete]
// CHECK:STDOUT:   %EqWith.WithSelf.Equal.type.424: type = fn_type @EqWith.WithSelf.Equal, @EqWith.WithSelf(%tuple.type.ab0, %EqWith.facet.11d) [concrete]
// CHECK:STDOUT:   %.88c: type = fn_type_with_self_type %EqWith.WithSelf.Equal.type.424, %EqWith.facet.11d [concrete]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.type.29a: type = fn_type @tuple.type.as.EqWith.impl.Equal, @tuple.type.as.EqWith.impl(%int_2, %.5c9) [concrete]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.619: %tuple.type.as.EqWith.impl.Equal.type.29a = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.specific_fn: <specific function> = specific_function %tuple.type.as.EqWith.impl.Equal.619, @tuple.type.as.EqWith.impl.Equal(%int_2, %.5c9) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.Same: %Same.type = import_ref Main//generic, Same, loaded [concrete = constants.%Same]
// CHECK:STDOUT:   %Main.C: type = import_ref Main//owner, C, loaded [concrete = constants.%C]
// CHECK:STDOUT:   %Main.D: type = import_ref Main//owner, D, loaded [concrete = constants.%D]
// CHECK:STDOUT:   %Core.048aa3.1: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Bool = %Core.Bool
// CHECK:STDOUT:     .EqWith = %Core.EqWith
// CHECK:STDOUT:     .Optional = %Core.Optional
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/types/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %Core.EqWith: %EqWith.type.f77 = import_ref Core//prelude/operators/comparison, EqWith, loaded [concrete = constants.%EqWith.generic]
// CHECK:STDOUT:   %Main.import_ref.f37: @ptr.as.EqWith.impl.acd.%ptr.as.EqWith.impl.Equal.type (%ptr.as.EqWith.impl.Equal.type.a0b) = import_ref Main//owner, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @ptr.as.EqWith.impl.acd.%ptr.as.EqWith.impl.Equal (constants.%ptr.as.EqWith.impl.Equal.da1)]
// CHECK:STDOUT:   %Main.import_ref.fa9 = import_ref Main//owner, inst{{[0-9A-F]+}} [indirect], unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.afd = impl_witness_table (%Main.import_ref.f37, %Main.import_ref.fa9), @ptr.as.EqWith.impl.acd [concrete]
// CHECK:STDOUT:   %Main.import_ref.e42: @tuple.type.as.EqWith.impl.%tuple.type.as.EqWith.impl.Equal.type (%tuple.type.as.EqWith.impl.Equal.type.a5c) = import_ref Main//owner, inst{{[0-9A-F]+}} [indirect], loaded [symbolic = @tuple.type.as.EqWith.impl.%tuple.type.as.EqWith.impl.Equal (constants.%tuple.type.as.EqWith.impl.Equal.6b0)]
// CHECK:STDOUT:   %Main.import_ref.372 = import_ref Main//owner, inst{{[0-9A-F]+}} [indirect], unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.410 = impl_witness_table (%Main.import_ref.e42, %Main.import_ref.372), @tuple.type.as.EqWith.impl [concrete]
// CHECK:STDOUT:   %Main.import_ref.4ba: %ptr.as.EqWith.impl.Equal.type.0e1 = import_ref Main//owner, loc9_37, loaded [concrete = constants.%ptr.as.EqWith.impl.Equal.dde]
// CHECK:STDOUT:   %Main.import_ref.04c = import_ref Main//owner, loc10_40, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.85c = impl_witness_table (%Main.import_ref.4ba, %Main.import_ref.04c), @ptr.as.EqWith.impl.2e7 [concrete]
// CHECK:STDOUT:   %Core.Optional: %Optional.type = import_ref Core//prelude/types/optional, Optional, loaded [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %Core.import_ref.25a: %Destroy.type = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%Destroy.facet.2 (constants.%Destroy.facet.06d)]
// CHECK:STDOUT:   %Core.import_ref.2b6 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.f8f = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.05b: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Has.type (%ptr.as.OptionalStorage.impl.Has.type.8ee) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Has (constants.%ptr.as.OptionalStorage.impl.Has.440)]
// CHECK:STDOUT:   %Core.import_ref.8f2: @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Get.type (%ptr.as.OptionalStorage.impl.Get.type.105) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @ptr.as.OptionalStorage.impl.%ptr.as.OptionalStorage.impl.Get (constants.%ptr.as.OptionalStorage.impl.Get.582)]
// CHECK:STDOUT:   %Core.import_ref.906 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %OptionalStorage.impl_witness_table.224 = impl_witness_table (%Core.import_ref.25a, %Core.import_ref.2b6, %Core.import_ref.f8f, %Core.import_ref.05b, %Core.import_ref.8f2, %Core.import_ref.906), @ptr.as.OptionalStorage.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.543: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.846) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.495)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.c18 = impl_witness_table (%Core.import_ref.543), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.6b8: @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.Equal.type (%Optional.as.EqWith.impl.Equal.type.79e) = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, loaded [symbolic = @Optional.as.EqWith.impl.%Optional.as.EqWith.impl.Equal (constants.%Optional.as.EqWith.impl.Equal.aaa)]
// CHECK:STDOUT:   %Core.import_ref.df15 = import_ref Core//prelude/types/optional, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.cab = impl_witness_table (%Core.import_ref.6b8, %Core.import_ref.df15), @Optional.as.EqWith.impl [concrete]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %DirectC.decl: %DirectC.type = fn_decl @DirectC [concrete = constants.%DirectC] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.fcb = value_param_pattern [concrete = constants.%p.param_patt.9b8]
// CHECK:STDOUT:     %p.patt: %pattern_type.fcb = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt.ffd]
// CHECK:STDOUT:     %q.param_patt: %pattern_type.fcb = value_param_pattern [concrete = constants.%q.param_patt.1a6]
// CHECK:STDOUT:     %q.patt: %pattern_type.fcb = wrapper_binding_pattern q, %q.param_patt [concrete = constants.%q.patt.855]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc8_29.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc8_29.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc8_29.2: Core.Form = init_form %.loc8_29.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %p.param: %ptr.6b6 = value_param call_param0
// CHECK:STDOUT:     %.loc8_16: type = splice_block %ptr.loc8_16 [concrete = constants.%ptr.6b6] {
// CHECK:STDOUT:       %C.ref.loc8_15: type = name_ref C, imports.%Main.C [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc8_16: type = ptr_type %C.ref.loc8_15 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %ptr.6b6 = wrapper_binding p, %p.param
// CHECK:STDOUT:     %q.param: %ptr.6b6 = value_param call_param1
// CHECK:STDOUT:     %.loc8_23: type = splice_block %ptr.loc8_23 [concrete = constants.%ptr.6b6] {
// CHECK:STDOUT:       %C.ref.loc8_22: type = name_ref C, imports.%Main.C [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc8_23: type = ptr_type %C.ref.loc8_22 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %q: %ptr.6b6 = wrapper_binding q, %q.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %DirectD.decl: %DirectD.type = fn_decl @DirectD [concrete = constants.%DirectD] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.02f = value_param_pattern [concrete = constants.%p.param_patt.aa2]
// CHECK:STDOUT:     %p.patt: %pattern_type.02f = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt.1d1]
// CHECK:STDOUT:     %q.param_patt: %pattern_type.02f = value_param_pattern [concrete = constants.%q.param_patt.9f7]
// CHECK:STDOUT:     %q.patt: %pattern_type.02f = wrapper_binding_pattern q, %q.param_patt [concrete = constants.%q.patt.2f1]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc9_29.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc9_29.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc9_29.2: Core.Form = init_form %.loc9_29.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %p.param: %ptr.d57 = value_param call_param0
// CHECK:STDOUT:     %.loc9_16: type = splice_block %ptr.loc9_16 [concrete = constants.%ptr.d57] {
// CHECK:STDOUT:       %D.ref.loc9_15: type = name_ref D, imports.%Main.D [concrete = constants.%D]
// CHECK:STDOUT:       %ptr.loc9_16: type = ptr_type %D.ref.loc9_15 [concrete = constants.%ptr.d57]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %ptr.d57 = wrapper_binding p, %p.param
// CHECK:STDOUT:     %q.param: %ptr.d57 = value_param call_param1
// CHECK:STDOUT:     %.loc9_23: type = splice_block %ptr.loc9_23 [concrete = constants.%ptr.d57] {
// CHECK:STDOUT:       %D.ref.loc9_22: type = name_ref D, imports.%Main.D [concrete = constants.%D]
// CHECK:STDOUT:       %ptr.loc9_23: type = ptr_type %D.ref.loc9_22 [concrete = constants.%ptr.d57]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %q: %ptr.d57 = wrapper_binding q, %q.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %GenericC.decl: %GenericC.type = fn_decl @GenericC [concrete = constants.%GenericC] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.fcb = value_param_pattern [concrete = constants.%p.param_patt.9b8]
// CHECK:STDOUT:     %p.patt: %pattern_type.fcb = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt.ffd]
// CHECK:STDOUT:     %q.param_patt: %pattern_type.fcb = value_param_pattern [concrete = constants.%q.param_patt.1a6]
// CHECK:STDOUT:     %q.patt: %pattern_type.fcb = wrapper_binding_pattern q, %q.param_patt [concrete = constants.%q.patt.855]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc10_30.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc10_30.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc10_30.2: Core.Form = init_form %.loc10_30.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %p.param: %ptr.6b6 = value_param call_param0
// CHECK:STDOUT:     %.loc10_17: type = splice_block %ptr.loc10_17 [concrete = constants.%ptr.6b6] {
// CHECK:STDOUT:       %C.ref.loc10_16: type = name_ref C, imports.%Main.C [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc10_17: type = ptr_type %C.ref.loc10_16 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %ptr.6b6 = wrapper_binding p, %p.param
// CHECK:STDOUT:     %q.param: %ptr.6b6 = value_param call_param1
// CHECK:STDOUT:     %.loc10_24: type = splice_block %ptr.loc10_24 [concrete = constants.%ptr.6b6] {
// CHECK:STDOUT:       %C.ref.loc10_23: type = name_ref C, imports.%Main.C [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc10_24: type = ptr_type %C.ref.loc10_23 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %q: %ptr.6b6 = wrapper_binding q, %q.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %GenericD.decl: %GenericD.type = fn_decl @GenericD [concrete = constants.%GenericD] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.02f = value_param_pattern [concrete = constants.%p.param_patt.aa2]
// CHECK:STDOUT:     %p.patt: %pattern_type.02f = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt.1d1]
// CHECK:STDOUT:     %q.param_patt: %pattern_type.02f = value_param_pattern [concrete = constants.%q.param_patt.9f7]
// CHECK:STDOUT:     %q.patt: %pattern_type.02f = wrapper_binding_pattern q, %q.param_patt [concrete = constants.%q.patt.2f1]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc11_30.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc11_30.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc11_30.2: Core.Form = init_form %.loc11_30.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %p.param: %ptr.d57 = value_param call_param0
// CHECK:STDOUT:     %.loc11_17: type = splice_block %ptr.loc11_17 [concrete = constants.%ptr.d57] {
// CHECK:STDOUT:       %D.ref.loc11_16: type = name_ref D, imports.%Main.D [concrete = constants.%D]
// CHECK:STDOUT:       %ptr.loc11_17: type = ptr_type %D.ref.loc11_16 [concrete = constants.%ptr.d57]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %ptr.d57 = wrapper_binding p, %p.param
// CHECK:STDOUT:     %q.param: %ptr.d57 = value_param call_param1
// CHECK:STDOUT:     %.loc11_24: type = splice_block %ptr.loc11_24 [concrete = constants.%ptr.d57] {
// CHECK:STDOUT:       %D.ref.loc11_23: type = name_ref D, imports.%Main.D [concrete = constants.%D]
// CHECK:STDOUT:       %ptr.loc11_24: type = ptr_type %D.ref.loc11_23 [concrete = constants.%ptr.d57]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %q: %ptr.d57 = wrapper_binding q, %q.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %OptionalC.decl: %OptionalC.type = fn_decl @OptionalC [concrete = constants.%OptionalC] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.85d = value_param_pattern [concrete = constants.%a.param_patt.508]
// CHECK:STDOUT:     %a.patt: %pattern_type.85d = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.01f]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.85d = value_param_pattern [concrete = constants.%b.param_patt.ceb]
// CHECK:STDOUT:     %b.patt: %pattern_type.85d = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.739]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc12_61.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc12_61.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc12_61.2: Core.Form = init_form %.loc12_61.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %Optional.6d8 = value_param call_param0
// CHECK:STDOUT:     %.loc12_33.1: type = splice_block %Optional.loc12_33 [concrete = constants.%Optional.6d8] {
// CHECK:STDOUT:       %Core.ref.loc12_17: <namespace> = name_ref Core, imports.%Core.048aa3.1 [concrete = imports.%Core.048aa3.1]
// CHECK:STDOUT:       %Optional.ref.loc12_21: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %C.ref.loc12_31: type = name_ref C, imports.%Main.C [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc12_32: type = ptr_type %C.ref.loc12_31 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:       %OptionalStorage.facet.loc12_33: %OptionalStorage.type = facet_value %ptr.loc12_32, (constants.%OptionalStorage.impl_witness.c1b) [concrete = constants.%OptionalStorage.facet.aac]
// CHECK:STDOUT:       %.loc12_33.2: %OptionalStorage.type = converted %ptr.loc12_32, %OptionalStorage.facet.loc12_33 [concrete = constants.%OptionalStorage.facet.aac]
// CHECK:STDOUT:       %Optional.loc12_33: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.aac) [concrete = constants.%Optional.6d8]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %Optional.6d8 = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %Optional.6d8 = value_param call_param1
// CHECK:STDOUT:     %.loc12_55.1: type = splice_block %Optional.loc12_55 [concrete = constants.%Optional.6d8] {
// CHECK:STDOUT:       %Core.ref.loc12_39: <namespace> = name_ref Core, imports.%Core.048aa3.1 [concrete = imports.%Core.048aa3.1]
// CHECK:STDOUT:       %Optional.ref.loc12_43: %Optional.type = name_ref Optional, imports.%Core.Optional [concrete = constants.%Optional.generic]
// CHECK:STDOUT:       %C.ref.loc12_53: type = name_ref C, imports.%Main.C [concrete = constants.%C]
// CHECK:STDOUT:       %ptr.loc12_54: type = ptr_type %C.ref.loc12_53 [concrete = constants.%ptr.6b6]
// CHECK:STDOUT:       %OptionalStorage.facet.loc12_55: %OptionalStorage.type = facet_value %ptr.loc12_54, (constants.%OptionalStorage.impl_witness.c1b) [concrete = constants.%OptionalStorage.facet.aac]
// CHECK:STDOUT:       %.loc12_55.2: %OptionalStorage.type = converted %ptr.loc12_54, %OptionalStorage.facet.loc12_55 [concrete = constants.%OptionalStorage.facet.aac]
// CHECK:STDOUT:       %Optional.loc12_55: type = class_type @Optional, @Optional(constants.%OptionalStorage.facet.aac) [concrete = constants.%Optional.6d8]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %Optional.6d8 = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %TupleOfPointers.decl: %TupleOfPointers.type = fn_decl @TupleOfPointers [concrete = constants.%TupleOfPointers] {
// CHECK:STDOUT:     %a.param_patt: %pattern_type.4d9 = value_param_pattern [concrete = constants.%a.param_patt.11e]
// CHECK:STDOUT:     %a.patt: %pattern_type.4d9 = wrapper_binding_pattern a, %a.param_patt [concrete = constants.%a.patt.7ea]
// CHECK:STDOUT:     %b.param_patt: %pattern_type.4d9 = value_param_pattern [concrete = constants.%b.param_patt.7ed]
// CHECK:STDOUT:     %b.patt: %pattern_type.4d9 = wrapper_binding_pattern b, %b.param_patt [concrete = constants.%b.patt.f36]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc15_53.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc15_53.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc15_53.2: Core.Form = init_form %.loc15_53.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %a.param: %tuple.type.ab0 = value_param call_param0
// CHECK:STDOUT:     %.loc15_32.1: type = splice_block %.loc15_32.3 [concrete = constants.%tuple.type.ab0] {
// CHECK:STDOUT:       %i32.loc15_24: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %ptr.loc15_27: type = ptr_type %i32.loc15_24 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:       %D.ref.loc15_30: type = name_ref D, imports.%Main.D [concrete = constants.%D]
// CHECK:STDOUT:       %ptr.loc15_31: type = ptr_type %D.ref.loc15_30 [concrete = constants.%ptr.d57]
// CHECK:STDOUT:       %.loc15_32.2: %tuple.type.315 = tuple_literal (%ptr.loc15_27, %ptr.loc15_31) [concrete = constants.%tuple.413]
// CHECK:STDOUT:       %.loc15_32.3: type = converted %.loc15_32.2, constants.%tuple.type.ab0 [concrete = constants.%tuple.type.ab0]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: %tuple.type.ab0 = wrapper_binding a, %a.param
// CHECK:STDOUT:     %b.param: %tuple.type.ab0 = value_param call_param1
// CHECK:STDOUT:     %.loc15_47.1: type = splice_block %.loc15_47.3 [concrete = constants.%tuple.type.ab0] {
// CHECK:STDOUT:       %i32.loc15_39: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %ptr.loc15_42: type = ptr_type %i32.loc15_39 [concrete = constants.%ptr.a17]
// CHECK:STDOUT:       %D.ref.loc15_45: type = name_ref D, imports.%Main.D [concrete = constants.%D]
// CHECK:STDOUT:       %ptr.loc15_46: type = ptr_type %D.ref.loc15_45 [concrete = constants.%ptr.d57]
// CHECK:STDOUT:       %.loc15_47.2: %tuple.type.315 = tuple_literal (%ptr.loc15_42, %ptr.loc15_46) [concrete = constants.%tuple.413]
// CHECK:STDOUT:       %.loc15_47.3: type = converted %.loc15_47.2, constants.%tuple.type.ab0 [concrete = constants.%tuple.type.ab0]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: %tuple.type.ab0 = wrapper_binding b, %b.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param2
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DirectC(%p.param: %ptr.6b6, %q.param: %ptr.6b6) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %ptr.6b6 = name_ref p, %p
// CHECK:STDOUT:   %q.ref: %ptr.6b6 = name_ref q, %q
// CHECK:STDOUT:   %impl.elem0: %.d0e = impl_witness_access constants.%EqWith.impl_witness.daf, element0 [concrete = constants.%ptr.as.EqWith.impl.Equal.dde]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %p.ref, %impl.elem0
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.call: init bool = call %bound_method(%p.ref, %q.ref)
// CHECK:STDOUT:   return %ptr.as.EqWith.impl.Equal.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DirectD(%p.param: %ptr.d57, %q.param: %ptr.d57) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: %ptr.d57 = name_ref p, %p
// CHECK:STDOUT:   %q.ref: %ptr.d57 = name_ref q, %q
// CHECK:STDOUT:   %impl.elem0: %.d1d = impl_witness_access constants.%EqWith.impl_witness.b0b, element0 [concrete = constants.%ptr.as.EqWith.impl.Equal.c93]
// CHECK:STDOUT:   %bound_method.loc9_45.1: <bound method> = bound_method %p.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @ptr.as.EqWith.impl.Equal.1(constants.%D) [concrete = constants.%ptr.as.EqWith.impl.Equal.specific_fn.f60]
// CHECK:STDOUT:   %bound_method.loc9_45.2: <bound method> = bound_method %p.ref, %specific_fn
// CHECK:STDOUT:   %ptr.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc9_45.2(%p.ref, %q.ref)
// CHECK:STDOUT:   return %ptr.as.EqWith.impl.Equal.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @GenericC(%p.param: %ptr.6b6, %q.param: %ptr.6b6) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Same.ref: %Same.type = name_ref Same, imports.%Main.Same [concrete = constants.%Same]
// CHECK:STDOUT:   %p.ref: %ptr.6b6 = name_ref p, %p
// CHECK:STDOUT:   %q.ref: %ptr.6b6 = name_ref q, %q
// CHECK:STDOUT:   %Same.specific_fn: <specific function> = specific_function %Same.ref, @Same(constants.%C) [concrete = constants.%Same.specific_fn.b39]
// CHECK:STDOUT:   %Same.call: init bool = call %Same.specific_fn(%p.ref, %q.ref)
// CHECK:STDOUT:   return %Same.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @GenericD(%p.param: %ptr.d57, %q.param: %ptr.d57) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Same.ref: %Same.type = name_ref Same, imports.%Main.Same [concrete = constants.%Same]
// CHECK:STDOUT:   %p.ref: %ptr.d57 = name_ref p, %p
// CHECK:STDOUT:   %q.ref: %ptr.d57 = name_ref q, %q
// CHECK:STDOUT:   %Same.specific_fn: <specific function> = specific_function %Same.ref, @Same(constants.%D) [concrete = constants.%Same.specific_fn.b0b]
// CHECK:STDOUT:   %Same.call: init bool = call %Same.specific_fn(%p.ref, %q.ref)
// CHECK:STDOUT:   return %Same.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @OptionalC(%a.param: %Optional.6d8, %b.param: %Optional.6d8) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %Optional.6d8 = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %Optional.6d8 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.a69 = impl_witness_access constants.%EqWith.impl_witness.99f, element0 [concrete = constants.%Optional.as.EqWith.impl.Equal.be9]
// CHECK:STDOUT:   %bound_method.loc13_12.1: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Optional.as.EqWith.impl.Equal(constants.%facet_value.73c) [concrete = constants.%Optional.as.EqWith.impl.Equal.specific_fn]
// CHECK:STDOUT:   %bound_method.loc13_12.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc13_12.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %Optional.as.EqWith.impl.Equal.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @TupleOfPointers(%a.param: %tuple.type.ab0, %b.param: %tuple.type.ab0) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: %tuple.type.ab0 = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %tuple.type.ab0 = name_ref b, %b
// CHECK:STDOUT:   %impl.elem0: %.88c = impl_witness_access constants.%EqWith.impl_witness.ea5, element0 [concrete = constants.%tuple.type.as.EqWith.impl.Equal.619]
// CHECK:STDOUT:   %bound_method.loc15_69.1: <bound method> = bound_method %a.ref, %impl.elem0
// CHECK:STDOUT:   %int_2.loc15_69.1: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc15_69.1: %pack_type.b7f = pack_value (constants.%ptr.a17, constants.%ptr.d57) [concrete = constants.%.d97]
// CHECK:STDOUT:   %int_2.loc15_69.2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc15_69.2: %pack_type.b7f = pack_value (constants.%ptr.a17, constants.%ptr.d57) [concrete = constants.%.d97]
// CHECK:STDOUT:   %int_2.loc15_69.3: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc15_69.3: %pack_type.b7f = pack_value (constants.%ptr.a17, constants.%ptr.d57) [concrete = constants.%.d97]
// CHECK:STDOUT:   %int_2.loc15_69.4: Core.IntLiteral = int_value 2 [concrete = constants.%int_2]
// CHECK:STDOUT:   %.loc15_69.4: %pack_type.b7f = pack_value (constants.%ptr.a17, constants.%ptr.d57) [concrete = constants.%.d97]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @tuple.type.as.EqWith.impl.Equal(constants.%int_2, constants.%.5c9) [concrete = constants.%tuple.type.as.EqWith.impl.Equal.specific_fn]
// CHECK:STDOUT:   %bound_method.loc15_69.2: <bound method> = bound_method %a.ref, %specific_fn
// CHECK:STDOUT:   %tuple.type.as.EqWith.impl.Equal.call: init bool = call %bound_method.loc15_69.2(%a.ref, %b.ref)
// CHECK:STDOUT:   return %tuple.type.as.EqWith.impl.Equal.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
