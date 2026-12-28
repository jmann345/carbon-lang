// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/choice/owned_payload.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/choice/owned_payload.carbon

// --- owned_payload.carbon
library "[[@TEST_NAME]]";

class Resource {
  var n: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.n = self.n}; } }
  impl as Core.DestroyImpl { fn Op(ref unused self) {} }
}

//@dump-sem-ir-begin
choice Holder { Some(r: Resource, n: i32), Number(n: i32), None }

fn Copy(p: Holder*) {
  var unused copy: Holder = *p;
}
//@dump-sem-ir-end

// --- fail_todo_generic_choice.carbon
library "[[@TEST_NAME]]";

class Resource {
  var n: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.n = self.n}; } }
}

// The class is rejected although it doesn't depend on `T`.
// CHECK:STDERR:        ╭─┤ fail_todo_generic_choice.carbon:[[@LINE+9]]:32
// CHECK:STDERR: ->     │ choice Generic(T: type) { Class(r: Resource), Value(t: T) }
// CHECK:STDERR:        ·                                ━━━━━━┳━━━━━━
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `generic choice alternative payload that is not trivially copyable and destructible`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice Generic(T: type) { Class(r: Resource), Value(t: T) }

// --- fail_todo_use_in_cpp.carbon
library "[[@TEST_NAME]]";

import Cpp inline "template <typename T> void Use(const T& t) { T copy = t; }";

class Resource {
  var n: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.n = self.n}; } }
  impl as Core.DestroyImpl { fn Op(ref unused self) {} }
}

// CHECK:STDERR:        ╭─┤ fail_todo_use_in_cpp.carbon:[[@LINE+9]]:1
// CHECK:STDERR: ->     │ choice Holder { Some(r: Resource), None }
// CHECK:STDERR:        · ━━━━━━━┳━━━━━━━
// CHECK:STDERR:        · ┏━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `use in C++ of a choice whose payload is not trivially copyable and destructible`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice Holder { Some(r: Resource), None }

fn F(p: Holder*) {
  Cpp.Use(*p);
}

// --- fail_todo_cpp_payload.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''
struct Node {
  Node() : self(this) {}
  Node(const Node&) : self(this) {}
  ~Node() {}
  Node* self;
};
''';

class Box {
  var n: Cpp.Node;
  impl as Core.Copy { fn Op(self) -> Self { return {.n = self.n}; } }
}

// CHECK:STDERR:        ╭─┤ fail_todo_cpp_payload.carbon:[[@LINE+9]]:21
// CHECK:STDERR: ->     │ choice Direct { Some(n: Cpp.Node), None }
// CHECK:STDERR:        ·                     ━━━━━━┳━━━━━━
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `choice alternative payload that can't be moved by copying its bytes`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice Direct { Some(n: Cpp.Node), None }
// CHECK:STDERR:        ╭─┤ fail_todo_cpp_payload.carbon:[[@LINE+9]]:22
// CHECK:STDERR: ->     │ choice InClass { Some(b: Box), None }
// CHECK:STDERR:        ·                      ━━━━┳━━━
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `choice alternative payload that can't be moved by copying its bytes`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice InClass { Some(b: Box), None }
// CHECK:STDERR:        ╭─┤ fail_todo_cpp_payload.carbon:[[@LINE+9]]:22
// CHECK:STDERR: ->     │ choice InTuple { Some(t: (i32, Cpp.Node)), None }
// CHECK:STDERR:        ·                      ━━━━━━━━━━┳━━━━━━━━━
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: semantics TODO:
// CHECK:STDERR:        · ┃        `choice alternative payload that can't be moved by copying its bytes`
// CHECK:STDERR:        · ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice InTuple { Some(t: (i32, Cpp.Node)), None }

// --- fail_impl_for_tuple_after_choice.carbon
library "[[@TEST_NAME]]";

class Tag { extend adapt i32; }
// CHECK:STDERR:        ╭─┤ fail_impl_for_tuple_after_choice.carbon:[[@LINE+18]]:22
// CHECK:STDERR: ->     │ choice InTuple { Some(t: (Tag, i32)), None }
// CHECK:STDERR:        ·                      ┳━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                      ┗━━┫ error: found `impl` that would change the result of an
// CHECK:STDERR:        ·                         ┃        earlier use of `(Tag, i32) as Copy`
// CHECK:STDERR:        ·                         ┃        [PoisonedImplLookupConcreteResult]
// CHECK:STDERR:        │ impl (Tag, i32) as Core.Copy {
// CHECK:STDERR:        · ──────────────┬───────────────
// CHECK:STDERR:        ·               ╰──┤ the use would select the `impl` here but it was not found yet
// CHECK:STDERR:        ·                  │ [PoisonedImplLookupConcreteResultNoteBadImpl]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ {{.*}}/prelude/copy.carbon
// CHECK:STDERR:        │ impl forall [... each T: Copy] (... each T) as Copy {
// CHECK:STDERR:        · ──────────────────────────┬──────────────────────────
// CHECK:STDERR:        ·                           ╰──┤ the use had selected the `impl` here
// CHECK:STDERR:        ·                              │ [PoisonedImplLookupConcreteResultNotePreviousImpl]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice InTuple { Some(t: (Tag, i32)), None }
impl (Tag, i32) as Core.Copy {
  fn Op(self) -> Self { return (self.0, self.1); }
}

// --- fail_impl_for_struct_after_choice.carbon
library "[[@TEST_NAME]]";

class Tag { extend adapt i32; }
// CHECK:STDERR:        ╭─┤ fail_impl_for_struct_after_choice.carbon:[[@LINE+19]]:23
// CHECK:STDERR: ->     │ choice InStruct { Some(s: {.t: Tag, .n: i32}), None }
// CHECK:STDERR:        ·                       ┳━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                       ┗━━┫ error: found `impl` that would change the result of
// CHECK:STDERR:        ·                          ┃        an earlier use of
// CHECK:STDERR:        ·                          ┃        `{.t: Tag, .n: i32} as DestroyImpl`
// CHECK:STDERR:        ·                          ┃        [PoisonedImplLookupConcreteResult]
// CHECK:STDERR:        │ impl {.t: Tag, .n: i32} as Core.DestroyImpl {
// CHECK:STDERR:        · ──────────────┬──────────────────────────────
// CHECK:STDERR:        ·               ╰──┤ the use would select the `impl` here but it was not found yet
// CHECK:STDERR:        ·                  │ [PoisonedImplLookupConcreteResultNoteBadImpl]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        ├─┤ {{.*}}/prelude/destroy.carbon
// CHECK:STDERR:        │ impl forall [T: SubobjectDestroy] T as DestroyImpl {
// CHECK:STDERR:        · ──────────────────────────┬─────────────────────────
// CHECK:STDERR:        ·                           ╰──┤ the use had selected the `impl` here
// CHECK:STDERR:        ·                              │ [PoisonedImplLookupConcreteResultNotePreviousImpl]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice InStruct { Some(s: {.t: Tag, .n: i32}), None }
impl {.t: Tag, .n: i32} as Core.DestroyImpl {
  fn Op(ref unused self) {}
}

// CHECK:STDOUT: --- owned_payload.carbon = $owned_payload
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Resource: type = class_type @Resource [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %Copy.type.b77: type = facet_type <@Copy.1> [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.7f7: <witness> = impl_witness @Resource.as.Copy.impl.%Copy.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.4f5: type = pattern_type %Resource [concrete]
// CHECK:STDOUT:   %Resource.as.Copy.impl.Op.type: type = fn_type @Resource.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %Resource.as.Copy.impl.Op: %Resource.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.facet.87b: %Copy.type.b77 = facet_value %Resource, (%Copy.impl_witness.7f7) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f35: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.87b) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.e4d: <witness> = impl_witness @Resource.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %struct_type.n: type = struct_type {.n: %i32} [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.b73: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.40d: %Int.as.Copy.impl.Op.type.b73 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.2b9: <witness> = impl_witness imports.%Copy.impl_witness_table.a42, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet.35a: %Copy.type.b77 = facet_value %i32, (%Copy.impl_witness.2b9) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.0a9: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.35a) [concrete]
// CHECK:STDOUT:   %.14c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.0a9, %Copy.facet.35a [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.54f: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.429: %Int.as.Copy.impl.Op.type.54f = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.429, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %Holder: type = class_type @Holder [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %u2: type = class_type @UInt, @UInt(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc10_41.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.4: %SubobjectDestroy.WithSelf.Op.type.2cb159.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %tuple.type.f50: type = tuple_type (%Resource, %i32) [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.bd7: type = custom_layout_type {size=8, align=4, .Some@0: %tuple.type.f50, .Number@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.a11: type = struct_type {.discriminant: %u2, .payload: %.bd7} [concrete]
// CHECK:STDOUT:   %complete_type.cc9: <witness> = complete_type_witness %struct_type.discriminant.payload.a11 [concrete]
// CHECK:STDOUT:   %struct_type.discriminant: type = struct_type {.discriminant: %u2} [concrete]
// CHECK:STDOUT:   %_.param_patt.47b: %pattern_type.4f5 = value_param_pattern [concrete]
// CHECK:STDOUT:   %_.patt.d88: %pattern_type.4f5 = wrapper_binding_pattern _, %_.param_patt.47b [concrete]
// CHECK:STDOUT:   %_.param_patt.477: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %_.patt.493: %pattern_type.d94 = wrapper_binding_pattern _, %_.param_patt.477 [concrete]
// CHECK:STDOUT:   %.36b: Core.Form = init_form %Holder [concrete]
// CHECK:STDOUT:   %pattern_type.4e9: type = pattern_type %Holder [concrete]
// CHECK:STDOUT:   %return.param_patt.325: %pattern_type.4e9 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.7ee: %pattern_type.4e9 = return_slot_pattern %return.param_patt.325, %Holder [concrete]
// CHECK:STDOUT:   %Holder.Some.type: type = fn_type @Holder.Some [concrete]
// CHECK:STDOUT:   %Holder.Some: %Holder.Some.type = struct_value () [concrete]
// CHECK:STDOUT:   %u2.builtin: type = int_type unsigned, %int_2.ecc [concrete]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.173: type = facet_type <@ImplicitAs, @ImplicitAs(%u2)> [concrete]
// CHECK:STDOUT:   %To.586: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%To.586) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.0b3: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.7d7, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.173 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.0b3) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.824: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%u2, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.14a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.824, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.548: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.4c8(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.a33: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.548 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.950: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.a33 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.a33, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %bound_method.afa: <bound method> = bound_method %int_0.5c6, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_0.fdb: %u2 = int_value 0 [concrete]
// CHECK:STDOUT:   %.617: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f35, %Copy.facet.87b [concrete]
// CHECK:STDOUT:   %Holder.Number.type: type = fn_type @Holder.Number [concrete]
// CHECK:STDOUT:   %Holder.Number: %Holder.Number.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.d97: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.a33 [concrete]
// CHECK:STDOUT:   %bound_method.b18: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.cd4: %u2 = int_value 1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9ae: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.a33 [concrete]
// CHECK:STDOUT:   %bound_method.7e5: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_2.830: %u2 = int_value 2 [concrete]
// CHECK:STDOUT:   %struct: %struct_type.discriminant = struct_value (%int_2.830) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.d31: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.97e: %UInt.as.Copy.impl.Op.type.d31 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.655: <witness> = impl_witness imports.%Copy.impl_witness_table.bb0, @UInt.as.Copy.impl(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %Copy.facet.452: %Copy.type.b77 = facet_value %u2, (%Copy.impl_witness.655) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.b47: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.452) [concrete]
// CHECK:STDOUT:   %.15f: type = fn_type_with_self_type %Copy.WithSelf.Op.type.b47, %Copy.facet.452 [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.type.406: type = fn_type @UInt.as.Copy.impl.Op, @UInt.as.Copy.impl(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.8e1: %UInt.as.Copy.impl.Op.type.406 = struct_value () [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.bound: <bound method> = bound_method %int_2.830, %UInt.as.Copy.impl.Op.8e1 [concrete]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %UInt.as.Copy.impl.Op.8e1, @UInt.as.Copy.impl.Op(%int_2.ecc) [concrete]
// CHECK:STDOUT:   %bound_method.0e8: <bound method> = bound_method %int_2.830, %UInt.as.Copy.impl.Op.specific_fn [concrete]
// CHECK:STDOUT:   %uninit: %.bd7 = uninitialized_value [concrete]
// CHECK:STDOUT:   %Holder.val: %Holder = struct_value (%int_2.830, %uninit) [concrete]
// CHECK:STDOUT:   %.68f: ref %Holder = temporary invalid, %Holder.val [concrete]
// CHECK:STDOUT:   %ptr.8c1: type = ptr_type %Holder [concrete]
// CHECK:STDOUT:   %pattern_type.267: type = pattern_type %ptr.8c1 [concrete]
// CHECK:STDOUT:   %p.param_patt: %pattern_type.267 = value_param_pattern [concrete]
// CHECK:STDOUT:   %p.patt: %pattern_type.267 = wrapper_binding_pattern p, %p.param_patt [concrete]
// CHECK:STDOUT:   %Copy.type.705: type = fn_type @Copy.loc12 [concrete]
// CHECK:STDOUT:   %Copy: %Copy.type.705 = struct_value () [concrete]
// CHECK:STDOUT:   %copy.patt: %pattern_type.4e9 = ref_binding_pattern copy [concrete]
// CHECK:STDOUT:   %copy.var_patt: %pattern_type.4e9 = var_pattern %copy.patt [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.2ae: type = fn_type @Copy.WithSelf.Op.loc13 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.5ce: %Copy.WithSelf.Op.type.2ae = struct_value () [concrete]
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
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.d5d: <bound method> = bound_method %int_0.fdb, %UInt.as.EqWith.impl.Equal.3d0 [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.specific_fn.5fc: <specific function> = specific_function %UInt.as.EqWith.impl.Equal.3d0, @UInt.as.EqWith.impl.Equal.1(%int_2.ecc, %int_2.ecc) [concrete]
// CHECK:STDOUT:   %bound_method.10d: <bound method> = bound_method %int_0.fdb, %UInt.as.EqWith.impl.Equal.specific_fn.5fc [concrete]
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.bound.06e: <bound method> = bound_method %int_1.cd4, %UInt.as.EqWith.impl.Equal.3d0 [concrete]
// CHECK:STDOUT:   %bound_method.ea5: <bound method> = bound_method %int_1.cd4, %UInt.as.EqWith.impl.Equal.specific_fn.5fc [concrete]
// CHECK:STDOUT:   %custom_witness.579: <witness> = custom_witness (%Copy.WithSelf.Op.5ce), @Copy.1 [concrete]
// CHECK:STDOUT:   %Copy.facet.726: %Copy.type.b77 = facet_value %Holder, (%custom_witness.579) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.e93: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.726) [concrete]
// CHECK:STDOUT:   %.bbd: type = fn_type_with_self_type %Copy.WithSelf.Op.type.e93, %Copy.facet.726 [concrete]
// CHECK:STDOUT:   %Destroy.facet.ac9: %Destroy.type = facet_value %Resource, (%DestroyImpl.impl_witness.e4d, %custom_witness.d60edf.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc13_3.5 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.aa8: %SubobjectDestroy.type = facet_value %.bd7, (%custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.132: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.aa8) [concrete]
// CHECK:STDOUT:   %Destroy.facet.3ea: %Destroy.type = facet_value %.bd7, (%DestroyImpl.impl_witness.132, %custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.11: type = fn_type @SubobjectDestroy.WithSelf.Op.loc13_3.7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.11: %SubobjectDestroy.WithSelf.Op.type.2cb159.11 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.11: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.11), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d12: %SubobjectDestroy.type = facet_value %Holder, (%custom_witness.d60edf.11) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.0ef: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d12) [concrete]
// CHECK:STDOUT:   %Destroy.facet.3cd: %Destroy.type = facet_value %Holder, (%DestroyImpl.impl_witness.0ef, %custom_witness.d60edf.11) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.ffd: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.b73) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.40d)]
// CHECK:STDOUT:   %Copy.impl_witness_table.a42 = impl_witness_table (%Core.import_ref.ffd), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.dae: @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.f67) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.4c8.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.0eb)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.7d7 = impl_witness_table (%Core.import_ref.dae), @Core.IntLiteral.as.ImplicitAs.impl.4c8 [concrete]
// CHECK:STDOUT:   %Core.import_ref.6b5: @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op.type (%UInt.as.Copy.impl.Op.type.d31) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.Copy.impl.%UInt.as.Copy.impl.Op (constants.%UInt.as.Copy.impl.Op.97e)]
// CHECK:STDOUT:   %Copy.impl_witness_table.bb0 = impl_witness_table (%Core.import_ref.6b5), @UInt.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.ebc: @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal.type (%UInt.as.EqWith.impl.Equal.type.002) = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, loaded [symbolic = @UInt.as.EqWith.impl.b90.%UInt.as.EqWith.impl.Equal (constants.%UInt.as.EqWith.impl.Equal.65a)]
// CHECK:STDOUT:   %Core.import_ref.ee1 = import_ref Core//prelude/types/uint, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %EqWith.impl_witness_table.fe4 = impl_witness_table (%Core.import_ref.ebc, %Core.import_ref.ee1), @UInt.as.EqWith.impl.b90 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %Holder.Some.decl: %Holder.Some.type = fn_decl @Holder.Some [concrete = constants.%Holder.Some] {
// CHECK:STDOUT:     %_.param_patt.loc10_15.1: %pattern_type.4f5 = value_param_pattern [concrete = constants.%_.param_patt.47b]
// CHECK:STDOUT:     %_.patt.loc10_15.1: %pattern_type.4f5 = wrapper_binding_pattern _, %_.param_patt.loc10_15.1 [concrete = constants.%_.patt.d88]
// CHECK:STDOUT:     %_.param_patt.loc10_15.2: %pattern_type.d94 = value_param_pattern [concrete = constants.%_.param_patt.477]
// CHECK:STDOUT:     %_.patt.loc10_15.2: %pattern_type.d94 = wrapper_binding_pattern _, %_.param_patt.loc10_15.2 [concrete = constants.%_.patt.493]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.4e9 = out_param_pattern [concrete = constants.%return.param_patt.325]
// CHECK:STDOUT:     %return.patt: %pattern_type.4e9 = return_slot_pattern %return.param_patt, constants.%Holder [concrete = constants.%return.patt.7ee]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc10_15.8: Core.Form = init_form constants.%Holder [concrete = constants.%.36b]
// CHECK:STDOUT:     %_.param.loc10_15.1: %Resource = value_param call_param0
// CHECK:STDOUT:     %_.loc10_15.1: %Resource = wrapper_binding _, %_.param.loc10_15.1
// CHECK:STDOUT:     %_.param.loc10_15.2: %i32 = value_param call_param1
// CHECK:STDOUT:     %_.loc10_15.2: %i32 = wrapper_binding _, %_.param.loc10_15.2
// CHECK:STDOUT:     %return.param: ref %Holder = out_param call_param2
// CHECK:STDOUT:     %return: ref %Holder = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Holder.Number.decl: %Holder.Number.type = fn_decl @Holder.Number [concrete = constants.%Holder.Number] {
// CHECK:STDOUT:     %_.param_patt: %pattern_type.d94 = value_param_pattern [concrete = constants.%_.param_patt.477]
// CHECK:STDOUT:     %_.patt: %pattern_type.d94 = wrapper_binding_pattern _, %_.param_patt [concrete = constants.%_.patt.493]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.4e9 = out_param_pattern [concrete = constants.%return.param_patt.325]
// CHECK:STDOUT:     %return.patt: %pattern_type.4e9 = return_slot_pattern %return.param_patt, constants.%Holder [concrete = constants.%return.patt.7ee]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc10_15.9: Core.Form = init_form constants.%Holder [concrete = constants.%.36b]
// CHECK:STDOUT:     %_.param: %i32 = value_param call_param0
// CHECK:STDOUT:     %_: %i32 = wrapper_binding _, %_.param
// CHECK:STDOUT:     %return.param: ref %Holder = out_param call_param1
// CHECK:STDOUT:     %return: ref %Holder = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Holder.decl: type = class_decl @Holder [concrete = constants.%Holder] {} {}
// CHECK:STDOUT:   %Copy.decl: %Copy.type.705 = fn_decl @Copy.loc12 [concrete = constants.%Copy] {
// CHECK:STDOUT:     %p.param_patt: %pattern_type.267 = value_param_pattern [concrete = constants.%p.param_patt]
// CHECK:STDOUT:     %p.patt: %pattern_type.267 = wrapper_binding_pattern p, %p.param_patt [concrete = constants.%p.patt]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %p.param: %ptr.8c1 = value_param call_param0
// CHECK:STDOUT:     %.loc12: type = splice_block %ptr [concrete = constants.%ptr.8c1] {
// CHECK:STDOUT:       %Holder.ref.loc12: type = name_ref Holder, file.%Holder.decl [concrete = constants.%Holder]
// CHECK:STDOUT:       %ptr: type = ptr_type %Holder.ref.loc12 [concrete = constants.%ptr.8c1]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %p: %ptr.8c1 = wrapper_binding p, %p.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: class @Holder {
// CHECK:STDOUT:   %r.param: %Resource = value_param call_param0
// CHECK:STDOUT:   %Resource.ref: type = name_ref Resource, file.%Resource.decl [concrete = constants.%Resource]
// CHECK:STDOUT:   %r: %Resource = wrapper_binding r, %r.param
// CHECK:STDOUT:   %n.param.loc10_36: %i32 = value_param call_param1
// CHECK:STDOUT:   %i32.loc10_38: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %n.loc10_36: %i32 = wrapper_binding n, %n.param.loc10_36
// CHECK:STDOUT:   %n.param.loc10_52: %i32 = value_param call_param0
// CHECK:STDOUT:   %i32.loc10_54: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %n.loc10_52: %i32 = wrapper_binding n, %n.param.loc10_52
// CHECK:STDOUT:   %.loc10_65.1: type = custom_layout_type {size=8, align=4, .Some@0: %tuple.type.f50, .Number@0: %tuple.type.294} [concrete = constants.%.bd7]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness constants.%struct_type.discriminant.payload.a11 [concrete = constants.%complete_type.cc9]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %impl.elem0.loc10_65.1: %.14a = impl_witness_access constants.%ImplicitAs.impl_witness.0b3, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.a33]
// CHECK:STDOUT:   %bound_method.loc10_65.1: <bound method> = bound_method %int_2, %impl.elem0.loc10_65.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.9ae]
// CHECK:STDOUT:   %specific_fn.loc10_65.1: <specific function> = specific_function %impl.elem0.loc10_65.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc10_65.2: <bound method> = bound_method %int_2, %specific_fn.loc10_65.1 [concrete = constants.%bound_method.7e5]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u2 = call %bound_method.loc10_65.2(%int_2) [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc10_65.2: %u2 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc10_65.3: %u2 = converted %int_2, %.loc10_65.2 [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc10_65.4: %struct_type.discriminant = struct_literal (%.loc10_65.3) [concrete = constants.%struct]
// CHECK:STDOUT:   %impl.elem0.loc10_65.2: %.15f = impl_witness_access constants.%Copy.impl_witness.655, element0 [concrete = constants.%UInt.as.Copy.impl.Op.8e1]
// CHECK:STDOUT:   %bound_method.loc10_65.3: <bound method> = bound_method %.loc10_65.3, %impl.elem0.loc10_65.2 [concrete = constants.%UInt.as.Copy.impl.Op.bound]
// CHECK:STDOUT:   %specific_fn.loc10_65.2: <specific function> = specific_function %impl.elem0.loc10_65.2, @UInt.as.Copy.impl.Op(constants.%int_2.ecc) [concrete = constants.%UInt.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc10_65.4: <bound method> = bound_method %.loc10_65.3, %specific_fn.loc10_65.2 [concrete = constants.%bound_method.0e8]
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.call: init %u2 = call %bound_method.loc10_65.4(%.loc10_65.3) [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc10_65.5: ref %Holder = temporary_storage
// CHECK:STDOUT:   %.loc10_65.6: ref %u2 = class_element_access %.loc10_65.5, element0
// CHECK:STDOUT:   %.loc10_65.7: init %u2 to %.loc10_65.6 = in_place_init %UInt.as.Copy.impl.Op.call [concrete = constants.%int_2.830]
// CHECK:STDOUT:   %.loc10_65.8: ref %.bd7 = class_element_access %.loc10_65.5, element1
// CHECK:STDOUT:   %uninit: %.bd7 = uninitialized_value [concrete = constants.%uninit]
// CHECK:STDOUT:   %.loc10_65.9: init %.bd7 to %.loc10_65.8 = in_place_init %uninit [concrete = constants.%uninit]
// CHECK:STDOUT:   %.loc10_65.10: init %Holder to %.loc10_65.5 = class_init (%.loc10_65.7, %.loc10_65.9) [concrete = constants.%Holder.val]
// CHECK:STDOUT:   %.loc10_65.11: init %Holder = converted %.loc10_65.4, %.loc10_65.10 [concrete = constants.%Holder.val]
// CHECK:STDOUT:   %.loc10_65.12: ref %Holder = temporary %.loc10_65.5, %.loc10_65.11 [concrete = constants.%.68f]
// CHECK:STDOUT:   %.loc10_65.13: %Holder = acquire_value %.loc10_65.12 [concrete = constants.%Holder.val]
// CHECK:STDOUT:   %None: %Holder = alias_binding None, %.loc10_65.13 [concrete = constants.%Holder.val]
// CHECK:STDOUT:   complete_type_witness = %complete_type
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = constants.%Holder
// CHECK:STDOUT:   .Resource = <poisoned>
// CHECK:STDOUT:   .Some = generated.%Holder.Some.decl
// CHECK:STDOUT:   .Number = generated.%Holder.Number.decl
// CHECK:STDOUT:   .None = %None
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_41.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_41.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_41.3(%self.param: ref %struct_type.n) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc10_41.4(%self.param: ref %Resource) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Holder.Some(%_.param.loc10_15.1: %Resource, %_.param.loc10_15.2: %i32) -> out %return.param: %Holder {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc10_15.1: ref %u2 = class_element_access %return.param, element0
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc10_15.1: %.14a = impl_witness_access constants.%ImplicitAs.impl_witness.0b3, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.a33]
// CHECK:STDOUT:   %bound_method.loc10_15.1: <bound method> = bound_method %int_0, %impl.elem0.loc10_15.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.950]
// CHECK:STDOUT:   %specific_fn.loc10_15.1: <specific function> = specific_function %impl.elem0.loc10_15.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc10_15.2: <bound method> = bound_method %int_0, %specific_fn.loc10_15.1 [concrete = constants.%bound_method.afa]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u2 = call %bound_method.loc10_15.2(%int_0) [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc10_15.2: init %u2 = converted %int_0, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc10_15.3: init %u2 to %.loc10_15.1 = in_place_init %.loc10_15.2 [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc10_15.4: ref %.bd7 = class_element_access %return.param, element1
// CHECK:STDOUT:   %.loc10_15.5: ref %tuple.type.f50 = class_element_access %.loc10_15.4, element0
// CHECK:STDOUT:   %.loc10_42.1: %tuple.type.f50 = tuple_literal (%_.param.loc10_15.1, %_.param.loc10_15.2)
// CHECK:STDOUT:   %impl.elem0.loc10_15.2: %.617 = impl_witness_access constants.%Copy.impl_witness.7f7, element0 [concrete = constants.%Resource.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method.loc10_15.3: <bound method> = bound_method %_.param.loc10_15.1, %impl.elem0.loc10_15.2
// CHECK:STDOUT:   %tuple.elem0: ref %Resource = tuple_access %.loc10_15.5, element0
// CHECK:STDOUT:   %Resource.as.Copy.impl.Op.call: init %Resource to %tuple.elem0 = call %bound_method.loc10_15.3(%_.param.loc10_15.1)
// CHECK:STDOUT:   %impl.elem0.loc10_15.3: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc10_15.4: <bound method> = bound_method %_.param.loc10_15.2, %impl.elem0.loc10_15.3
// CHECK:STDOUT:   %specific_fn.loc10_15.2: <specific function> = specific_function %impl.elem0.loc10_15.3, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc10_15.5: <bound method> = bound_method %_.param.loc10_15.2, %specific_fn.loc10_15.2
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc10_15.5(%_.param.loc10_15.2)
// CHECK:STDOUT:   %tuple.elem1: ref %i32 = tuple_access %.loc10_15.5, element1
// CHECK:STDOUT:   %.loc10_42.2: init %i32 to %tuple.elem1 = in_place_init %Int.as.Copy.impl.Op.call
// CHECK:STDOUT:   %.loc10_42.3: init %tuple.type.f50 to %.loc10_15.5 = tuple_init (%Resource.as.Copy.impl.Op.call, %.loc10_42.2)
// CHECK:STDOUT:   %.loc10_15.6: init %tuple.type.f50 = converted %.loc10_42.1, %.loc10_42.3
// CHECK:STDOUT:   %.loc10_15.7: init %Holder to %return.param = class_init (%.loc10_15.3, %.loc10_15.6)
// CHECK:STDOUT:   return %.loc10_15.7 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Holder.Number(%_.param: %i32) -> out %return.param: %Holder {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc10_15.1: ref %u2 = class_element_access %return.param, element0
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc10_15.1: %.14a = impl_witness_access constants.%ImplicitAs.impl_witness.0b3, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.a33]
// CHECK:STDOUT:   %bound_method.loc10_15.1: <bound method> = bound_method %int_1, %impl.elem0.loc10_15.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.d97]
// CHECK:STDOUT:   %specific_fn.loc10_15.1: <specific function> = specific_function %impl.elem0.loc10_15.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc10_15.2: <bound method> = bound_method %int_1, %specific_fn.loc10_15.1 [concrete = constants.%bound_method.b18]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %u2 = call %bound_method.loc10_15.2(%int_1) [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc10_15.2: init %u2 = converted %int_1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc10_15.3: init %u2 to %.loc10_15.1 = in_place_init %.loc10_15.2 [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc10_15.4: ref %.bd7 = class_element_access %return.param, element1
// CHECK:STDOUT:   %.loc10_15.5: ref %tuple.type.294 = class_element_access %.loc10_15.4, element1
// CHECK:STDOUT:   %.loc10_58.1: %tuple.type.294 = tuple_literal (%_.param)
// CHECK:STDOUT:   %impl.elem0.loc10_15.2: %.14c = impl_witness_access constants.%Copy.impl_witness.2b9, element0 [concrete = constants.%Int.as.Copy.impl.Op.429]
// CHECK:STDOUT:   %bound_method.loc10_15.3: <bound method> = bound_method %_.param, %impl.elem0.loc10_15.2
// CHECK:STDOUT:   %specific_fn.loc10_15.2: <specific function> = specific_function %impl.elem0.loc10_15.2, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc10_15.4: <bound method> = bound_method %_.param, %specific_fn.loc10_15.2
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc10_15.4(%_.param)
// CHECK:STDOUT:   %.loc10_58.2: init %tuple.type.294 to %.loc10_15.5 = tuple_init (%Int.as.Copy.impl.Op.call)
// CHECK:STDOUT:   %.loc10_15.6: init %tuple.type.294 = converted %.loc10_58.1, %.loc10_58.2
// CHECK:STDOUT:   %.loc10_15.7: init %tuple.type.294 to %.loc10_15.5 = in_place_init %.loc10_15.6
// CHECK:STDOUT:   %.loc10_15.8: init %Holder to %return.param = class_init (%.loc10_15.3, %.loc10_15.7)
// CHECK:STDOUT:   return %.loc10_15.8 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Copy.loc12(%p.param: %ptr.8c1) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %copy.var: ref %Holder = var_storage %copy.var_patt
// CHECK:STDOUT:   %p.ref: %ptr.8c1 = name_ref p, %p
// CHECK:STDOUT:   %.loc13_29.1: ref %Holder = deref %p.ref
// CHECK:STDOUT:   %.loc13_29.2: %Holder = acquire_value %.loc13_29.1
// CHECK:STDOUT:   %.loc13_29.3: Core.Form = init_form constants.%Holder [concrete = constants.%.36b]
// CHECK:STDOUT:   %impl.elem0: %.bbd = impl_witness_access constants.%custom_witness.579, element0 [concrete = constants.%Copy.WithSelf.Op.5ce]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc13_29.2, %impl.elem0
// CHECK:STDOUT:   %.loc13_3.1: ref %Holder = splice_block %copy.var {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call: init %Holder to %.loc13_3.1 = call %bound_method(%.loc13_29.2)
// CHECK:STDOUT:   assign %copy.var, %Copy.WithSelf.Op.call
// CHECK:STDOUT:   %Holder.ref.loc13: type = name_ref Holder, file.%Holder.decl [concrete = constants.%Holder]
// CHECK:STDOUT:   %copy: ref %Holder = wrapper_binding copy, %copy.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %copy.patt: %pattern_type.4e9 = ref_binding_pattern copy [concrete = constants.%copy.patt]
// CHECK:STDOUT:     %copy.var_patt: %pattern_type.4e9 = var_pattern %copy.patt [concrete = constants.%copy.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Destroy.facet.loc13_3.1: %Destroy.type = facet_value constants.%Holder, (constants.%DestroyImpl.impl_witness.0ef, constants.%custom_witness.d60edf.11) [concrete = constants.%Destroy.facet.3cd]
// CHECK:STDOUT:   %.loc13_3.2: %Destroy.type = converted constants.%Holder, %Destroy.facet.loc13_3.1 [concrete = constants.%Destroy.facet.3cd]
// CHECK:STDOUT:   %Destroy.facet.loc13_3.2: %Destroy.type = facet_value constants.%Holder, (constants.%DestroyImpl.impl_witness.0ef, constants.%custom_witness.d60edf.11) [concrete = constants.%Destroy.facet.3cd]
// CHECK:STDOUT:   %.loc13_3.3: %Destroy.type = converted constants.%Holder, %Destroy.facet.loc13_3.2 [concrete = constants.%Destroy.facet.3cd]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%copy.var)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Copy.WithSelf.Op.loc13(%self.param: %Holder) -> out %return.param: %Holder {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc13_29.1: %.14a = impl_witness_access constants.%ImplicitAs.impl_witness.0b3, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.a33]
// CHECK:STDOUT:   %bound_method.loc13_29.1: <bound method> = bound_method %int_0, %impl.elem0.loc13_29.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.950]
// CHECK:STDOUT:   %specific_fn.loc13_29.1: <specific function> = specific_function %impl.elem0.loc13_29.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc13_29.2: <bound method> = bound_method %int_0, %specific_fn.loc13_29.1 [concrete = constants.%bound_method.afa]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_29.1: init %u2 = call %bound_method.loc13_29.2(%int_0) [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc13_29.1: %u2 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_29.1 [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc13_29.2: %u2 = converted %int_0, %.loc13_29.1 [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc13_29.3: ref %u2 = class_element_access %self.param, element0
// CHECK:STDOUT:   %impl.elem0.loc13_29.2: %.e0c = impl_witness_access constants.%EqWith.impl_witness.edc, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.3d0]
// CHECK:STDOUT:   %bound_method.loc13_29.3: <bound method> = bound_method %.loc13_29.2, %impl.elem0.loc13_29.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.d5d]
// CHECK:STDOUT:   %specific_fn.loc13_29.2: <specific function> = specific_function %impl.elem0.loc13_29.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_2.ecc, constants.%int_2.ecc) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.5fc]
// CHECK:STDOUT:   %bound_method.loc13_29.4: <bound method> = bound_method %.loc13_29.2, %specific_fn.loc13_29.2 [concrete = constants.%bound_method.10d]
// CHECK:STDOUT:   %.loc13_29.4: %u2 = acquire_value %.loc13_29.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc13_29.1: init bool = call %bound_method.loc13_29.4(%.loc13_29.2, %.loc13_29.4)
// CHECK:STDOUT:   %.loc13_29.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc13_29.1
// CHECK:STDOUT:   %.loc13_29.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc13_29.1, %.loc13_29.5
// CHECK:STDOUT:   if %.loc13_29.6 br !.loc13_29.1 else br !.loc13_29.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc13_29.1:
// CHECK:STDOUT:   %.loc13_29.7: ref %.bd7 = class_element_access %self.param, element1
// CHECK:STDOUT:   %.loc13_29.8: ref %tuple.type.f50 = class_element_access %.loc13_29.7, element0
// CHECK:STDOUT:   %tuple.elem0.loc13_29.1: ref %Resource = tuple_access %.loc13_29.8, element0
// CHECK:STDOUT:   %tuple.elem1: ref %i32 = tuple_access %.loc13_29.8, element1
// CHECK:STDOUT:   %Some.ref: %Holder.Some.type = name_ref Some, generated.%Holder.Some.decl [concrete = constants.%Holder.Some]
// CHECK:STDOUT:   %.loc13_29.9: ref %Holder = splice_block %return.param {}
// CHECK:STDOUT:   %.loc13_29.10: %Resource = acquire_value %tuple.elem0.loc13_29.1
// CHECK:STDOUT:   %.loc13_29.11: %i32 = acquire_value %tuple.elem1
// CHECK:STDOUT:   %Holder.Some.call: init %Holder to %.loc13_29.9 = call %Some.ref(%.loc13_29.10, %.loc13_29.11)
// CHECK:STDOUT:   return %Holder.Some.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc13_29.2:
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc13_29.3: %.14a = impl_witness_access constants.%ImplicitAs.impl_witness.0b3, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.a33]
// CHECK:STDOUT:   %bound_method.loc13_29.5: <bound method> = bound_method %int_1, %impl.elem0.loc13_29.3 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.d97]
// CHECK:STDOUT:   %specific_fn.loc13_29.3: <specific function> = specific_function %impl.elem0.loc13_29.3, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc13_29.6: <bound method> = bound_method %int_1, %specific_fn.loc13_29.3 [concrete = constants.%bound_method.b18]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_29.2: init %u2 = call %bound_method.loc13_29.6(%int_1) [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc13_29.12: %u2 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_29.2 [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc13_29.13: %u2 = converted %int_1, %.loc13_29.12 [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc13_29.14: ref %u2 = class_element_access %self.param, element0
// CHECK:STDOUT:   %impl.elem0.loc13_29.4: %.e0c = impl_witness_access constants.%EqWith.impl_witness.edc, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.3d0]
// CHECK:STDOUT:   %bound_method.loc13_29.7: <bound method> = bound_method %.loc13_29.13, %impl.elem0.loc13_29.4 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.06e]
// CHECK:STDOUT:   %specific_fn.loc13_29.4: <specific function> = specific_function %impl.elem0.loc13_29.4, @UInt.as.EqWith.impl.Equal.1(constants.%int_2.ecc, constants.%int_2.ecc) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.5fc]
// CHECK:STDOUT:   %bound_method.loc13_29.8: <bound method> = bound_method %.loc13_29.13, %specific_fn.loc13_29.4 [concrete = constants.%bound_method.ea5]
// CHECK:STDOUT:   %.loc13_29.15: %u2 = acquire_value %.loc13_29.14
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc13_29.2: init bool = call %bound_method.loc13_29.8(%.loc13_29.13, %.loc13_29.15)
// CHECK:STDOUT:   %.loc13_29.16: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc13_29.2
// CHECK:STDOUT:   %.loc13_29.17: bool = converted %UInt.as.EqWith.impl.Equal.call.loc13_29.2, %.loc13_29.16
// CHECK:STDOUT:   if %.loc13_29.17 br !.loc13_29.3 else br !.loc13_29.4
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc13_29.3:
// CHECK:STDOUT:   %.loc13_29.18: ref %.bd7 = class_element_access %self.param, element1
// CHECK:STDOUT:   %.loc13_29.19: ref %tuple.type.294 = class_element_access %.loc13_29.18, element1
// CHECK:STDOUT:   %tuple.elem0.loc13_29.2: ref %i32 = tuple_access %.loc13_29.19, element0
// CHECK:STDOUT:   %Number.ref: %Holder.Number.type = name_ref Number, generated.%Holder.Number.decl [concrete = constants.%Holder.Number]
// CHECK:STDOUT:   %.loc13_29.20: ref %Holder = splice_block %return.param {}
// CHECK:STDOUT:   %.loc13_29.21: %i32 = acquire_value %tuple.elem0.loc13_29.2
// CHECK:STDOUT:   %Holder.Number.call: init %Holder to %.loc13_29.20 = call %Number.ref(%.loc13_29.21)
// CHECK:STDOUT:   return %Holder.Number.call to %return.param
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc13_29.4:
// CHECK:STDOUT:   %.loc13_29.22: ref %u2 = class_element_access %self.param, element0
// CHECK:STDOUT:   %.loc13_29.23: %struct_type.discriminant = struct_literal (%.loc13_29.22)
// CHECK:STDOUT:   %.loc13_29.24: %u2 = acquire_value %.loc13_29.22
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.bound: <bound method> = bound_method %.loc13_29.24, constants.%UInt.as.Copy.impl.Op.8e1
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %bound_method.loc13_29.9: <bound method> = bound_method %.loc13_29.24, %UInt.as.Copy.impl.Op.specific_fn
// CHECK:STDOUT:   %UInt.as.Copy.impl.Op.call: init %u2 = call %bound_method.loc13_29.9(%.loc13_29.24)
// CHECK:STDOUT:   %.loc13_29.25: ref %u2 = class_element_access %return.param, element0
// CHECK:STDOUT:   %.loc13_29.26: init %u2 to %.loc13_29.25 = in_place_init %UInt.as.Copy.impl.Op.call
// CHECK:STDOUT:   %.loc13_29.27: ref %.bd7 = class_element_access %return.param, element1
// CHECK:STDOUT:   %uninit: %.bd7 = uninitialized_value [concrete = constants.%uninit]
// CHECK:STDOUT:   %.loc13_29.28: init %.bd7 to %.loc13_29.27 = in_place_init %uninit [concrete = constants.%uninit]
// CHECK:STDOUT:   %.loc13_29.29: init %Holder to %return.param = class_init (%.loc13_29.26, %.loc13_29.28)
// CHECK:STDOUT:   %.loc13_29.30: init %Holder = converted %.loc13_29.23, %.loc13_29.29
// CHECK:STDOUT:   return %.loc13_29.30 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_3.1(%self.param: ref %u2.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_3.2(%self.param: ref %u2) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_3.3(%self.param: ref %tuple.type.f50) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %tuple.elem1: ref %i32 = tuple_access %self.param, element1
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %Resource = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc13_3.1: %Destroy.type = facet_value constants.%Resource, (constants.%DestroyImpl.impl_witness.e4d, constants.%custom_witness.d60edf.4) [concrete = constants.%Destroy.facet.ac9]
// CHECK:STDOUT:   %.loc13_3.1: %Destroy.type = converted constants.%Resource, %Destroy.facet.loc13_3.1 [concrete = constants.%Destroy.facet.ac9]
// CHECK:STDOUT:   %Destroy.facet.loc13_3.2: %Destroy.type = facet_value constants.%Resource, (constants.%DestroyImpl.impl_witness.e4d, constants.%custom_witness.d60edf.4) [concrete = constants.%Destroy.facet.ac9]
// CHECK:STDOUT:   %.loc13_3.2: %Destroy.type = converted constants.%Resource, %Destroy.facet.loc13_3.2 [concrete = constants.%Destroy.facet.ac9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_3.4(%self.param: ref %tuple.type.294) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_3.5(%self.param: ref %.bd7) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_3.6(%self.param: ref %struct_type.discriminant.payload.a11) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc13_3.1: ref %.bd7 = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc13_3.1: %Destroy.type = facet_value constants.%.bd7, (constants.%DestroyImpl.impl_witness.132, constants.%custom_witness.d60edf.9) [concrete = constants.%Destroy.facet.3ea]
// CHECK:STDOUT:   %.loc13_3.2: %Destroy.type = converted constants.%.bd7, %Destroy.facet.loc13_3.1 [concrete = constants.%Destroy.facet.3ea]
// CHECK:STDOUT:   %Destroy.facet.loc13_3.2: %Destroy.type = facet_value constants.%.bd7, (constants.%DestroyImpl.impl_witness.132, constants.%custom_witness.d60edf.9) [concrete = constants.%Destroy.facet.3ea]
// CHECK:STDOUT:   %.loc13_3.3: %Destroy.type = converted constants.%.bd7, %Destroy.facet.loc13_3.2 [concrete = constants.%Destroy.facet.3ea]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc13_3.1)
// CHECK:STDOUT:   %.loc13_3.4: ref %u2 = struct_access %self.param, element0
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc13_3.7(%self.param: ref %Holder) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %impl.elem0.loc13_3.1: %.14a = impl_witness_access constants.%ImplicitAs.impl_witness.0b3, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.a33]
// CHECK:STDOUT:   %bound_method.loc13_3.1: <bound method> = bound_method %int_0, %impl.elem0.loc13_3.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.950]
// CHECK:STDOUT:   %specific_fn.loc13_3.1: <specific function> = specific_function %impl.elem0.loc13_3.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc13_3.2: <bound method> = bound_method %int_0, %specific_fn.loc13_3.1 [concrete = constants.%bound_method.afa]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_3.1: init %u2 = call %bound_method.loc13_3.2(%int_0) [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc13_3.1: %u2 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_3.1 [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc13_3.2: %u2 = converted %int_0, %.loc13_3.1 [concrete = constants.%int_0.fdb]
// CHECK:STDOUT:   %.loc13_3.3: ref %u2 = class_element_access %self.param, element0
// CHECK:STDOUT:   %impl.elem0.loc13_3.2: %.e0c = impl_witness_access constants.%EqWith.impl_witness.edc, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.3d0]
// CHECK:STDOUT:   %bound_method.loc13_3.3: <bound method> = bound_method %.loc13_3.2, %impl.elem0.loc13_3.2 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.d5d]
// CHECK:STDOUT:   %specific_fn.loc13_3.2: <specific function> = specific_function %impl.elem0.loc13_3.2, @UInt.as.EqWith.impl.Equal.1(constants.%int_2.ecc, constants.%int_2.ecc) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.5fc]
// CHECK:STDOUT:   %bound_method.loc13_3.4: <bound method> = bound_method %.loc13_3.2, %specific_fn.loc13_3.2 [concrete = constants.%bound_method.10d]
// CHECK:STDOUT:   %.loc13_3.4: %u2 = acquire_value %.loc13_3.3
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc13_3.1: init bool = call %bound_method.loc13_3.4(%.loc13_3.2, %.loc13_3.4)
// CHECK:STDOUT:   %.loc13_3.5: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc13_3.1
// CHECK:STDOUT:   %.loc13_3.6: bool = converted %UInt.as.EqWith.impl.Equal.call.loc13_3.1, %.loc13_3.5
// CHECK:STDOUT:   if %.loc13_3.6 br !.loc13_3.1 else br !.loc13_3.2
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc13_3.1:
// CHECK:STDOUT:   %.loc13_3.7: ref %.bd7 = class_element_access %self.param, element1
// CHECK:STDOUT:   %.loc13_3.8: ref %tuple.type.f50 = class_element_access %.loc13_3.7, element0
// CHECK:STDOUT:   %tuple.elem0.loc13_3.1: ref %Resource = tuple_access %.loc13_3.8, element0
// CHECK:STDOUT:   %tuple.elem1: ref %i32 = tuple_access %.loc13_3.8, element1
// CHECK:STDOUT:   %Destroy.facet.loc13_3.1: %Destroy.type = facet_value constants.%Resource, (constants.%DestroyImpl.impl_witness.e4d, constants.%custom_witness.d60edf.4) [concrete = constants.%Destroy.facet.ac9]
// CHECK:STDOUT:   %.loc13_3.9: %Destroy.type = converted constants.%Resource, %Destroy.facet.loc13_3.1 [concrete = constants.%Destroy.facet.ac9]
// CHECK:STDOUT:   %Destroy.facet.loc13_3.2: %Destroy.type = facet_value constants.%Resource, (constants.%DestroyImpl.impl_witness.e4d, constants.%custom_witness.d60edf.4) [concrete = constants.%Destroy.facet.ac9]
// CHECK:STDOUT:   %.loc13_3.10: %Destroy.type = converted constants.%Resource, %Destroy.facet.loc13_3.2 [concrete = constants.%Destroy.facet.ac9]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0.loc13_3.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc13_3.2:
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc13_3.3: %.14a = impl_witness_access constants.%ImplicitAs.impl_witness.0b3, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.a33]
// CHECK:STDOUT:   %bound_method.loc13_3.5: <bound method> = bound_method %int_1, %impl.elem0.loc13_3.3 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.d97]
// CHECK:STDOUT:   %specific_fn.loc13_3.3: <specific function> = specific_function %impl.elem0.loc13_3.3, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_2.ecc) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc13_3.6: <bound method> = bound_method %int_1, %specific_fn.loc13_3.3 [concrete = constants.%bound_method.b18]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_3.2: init %u2 = call %bound_method.loc13_3.6(%int_1) [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc13_3.11: %u2 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_3.2 [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc13_3.12: %u2 = converted %int_1, %.loc13_3.11 [concrete = constants.%int_1.cd4]
// CHECK:STDOUT:   %.loc13_3.13: ref %u2 = class_element_access %self.param, element0
// CHECK:STDOUT:   %impl.elem0.loc13_3.4: %.e0c = impl_witness_access constants.%EqWith.impl_witness.edc, element0 [concrete = constants.%UInt.as.EqWith.impl.Equal.3d0]
// CHECK:STDOUT:   %bound_method.loc13_3.7: <bound method> = bound_method %.loc13_3.12, %impl.elem0.loc13_3.4 [concrete = constants.%UInt.as.EqWith.impl.Equal.bound.06e]
// CHECK:STDOUT:   %specific_fn.loc13_3.4: <specific function> = specific_function %impl.elem0.loc13_3.4, @UInt.as.EqWith.impl.Equal.1(constants.%int_2.ecc, constants.%int_2.ecc) [concrete = constants.%UInt.as.EqWith.impl.Equal.specific_fn.5fc]
// CHECK:STDOUT:   %bound_method.loc13_3.8: <bound method> = bound_method %.loc13_3.12, %specific_fn.loc13_3.4 [concrete = constants.%bound_method.ea5]
// CHECK:STDOUT:   %.loc13_3.14: %u2 = acquire_value %.loc13_3.13
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc13_3.2: init bool = call %bound_method.loc13_3.8(%.loc13_3.12, %.loc13_3.14)
// CHECK:STDOUT:   %.loc13_3.15: bool = value_of_initializer %UInt.as.EqWith.impl.Equal.call.loc13_3.2
// CHECK:STDOUT:   %.loc13_3.16: bool = converted %UInt.as.EqWith.impl.Equal.call.loc13_3.2, %.loc13_3.15
// CHECK:STDOUT:   if %.loc13_3.16 br !.loc13_3.3 else br !.loc13_3.4
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc13_3.3:
// CHECK:STDOUT:   %.loc13_3.17: ref %.bd7 = class_element_access %self.param, element1
// CHECK:STDOUT:   %.loc13_3.18: ref %tuple.type.294 = class_element_access %.loc13_3.17, element1
// CHECK:STDOUT:   %tuple.elem0.loc13_3.2: ref %i32 = tuple_access %.loc13_3.18, element0
// CHECK:STDOUT:   return
// CHECK:STDOUT:
// CHECK:STDOUT: !.loc13_3.4:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
