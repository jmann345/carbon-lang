// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/choice/alternative_copy.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/choice/alternative_copy.carbon

// Choice copies through the synthesized `Core.Copy` witness (W-075,
// fork/w075/plan.md §2/§3): value-position consumption of a choice by an
// initializing destination — return position, `var` initialization,
// assignment — value-copies by way of `Copy.Op`, which for a choice self is
// the synthesized primitive-copy builtin (custom_witness.cpp
// `LookupChoiceCopyWitness`). These are the P-1 flips of the shapes that
// diagnosed `CopyOfUncopyableType` before the witness landed, plus the
// boundary shapes that never copied and the SF-1 shadowing pin.

// --- payload_free.carbon
library "[[@TEST_NAME]]";

choice Flag {
  Off,
  On
}

//@dump-sem-ir-begin
// Return position: the alternative constant value-copies into the return
// through the synthesized witness's `Copy.Op` call.
fn MakeOn() -> Flag { return Flag.On; }

// var initialization from the constant, assignment from the constant, and
// return of a choice-typed runtime binding: all three previously-diagnosed
// shapes on one variable.
fn RoundTrip() -> Flag {
  var f: Flag = Flag.Off;
  f = Flag.On;
  return f;
}
//@dump-sem-ir-end

// --- doc_shape.carbon
library "[[@TEST_NAME]]";

// The design's canonical example (docs/design/sum_types.md:63-66 declaration,
// :74-75 consumption, R27 spelling-diffed): `var` initialization from the
// empty alternative's constant, then the None-to-Some transition on the same
// variable.
choice Optional(T: type) {
  Some(value: T),
  None
}

//@dump-sem-ir-begin
fn DocShape() -> Optional(i32) {
  var my_opt: Optional(i32) = Optional(i32).None;
  my_opt = Optional(i32).Some(42);
  // The transition back — assigning the `.None` constant is the same copy
  // path — and the pointer-rep binding return.
  my_opt = Optional(i32).None;
  return my_opt;
}
//@dump-sem-ir-end

// --- payload_free_of_payload_choice.carbon
library "[[@TEST_NAME]]";

// The W-075 minting shape (the W69b gate round's falsified P-5 sketch): a
// payload-carrying choice's payload-free alternative constant returned by
// value. `Pair(i64)` is pointer-rep/in-place, so the synthesized `Copy.Op`
// call carries a return slot.
choice Pair(T: type) {
  Both(x: T, y: T),
  Neither
}

//@dump-sem-ir-begin
fn MakeNeither() -> Pair(i64) { return Pair(i64).Neither; }
//@dump-sem-ir-end

// --- boundary.carbon
library "[[@TEST_NAME]]";

choice Flag {
  Off,
  On
}

fn Take(unused f: Flag) -> i32 { return 0; }

//@dump-sem-ir-begin
// Unaffected shapes (fork/w075/plan.md §0): a `let` binds the constant VALUE
// directly and a value param is a value binding — neither converts to an
// initializing destination, so no `Copy.Op` call appears in this dump.
let flag: Flag = Flag.On;

fn PassByValue() -> i32 { return Take(Flag.Off); }
//@dump-sem-ir-end

// --- generic.carbon
library "[[@TEST_NAME]]";

choice Opt(T: type) {
  Some(value: T),
  None
}

//@dump-sem-ir-begin
// Symbolic self: the copy inside the generic body defers witness building
// (`LookupChoiceCopyWitness` answers yes with `InstId::None`, the destroy
// posture); the concrete instantiation builds the primitive-copy witness at
// monomorphization — the least-exercised link (fork/w075/plan.md §5, P-1).
fn Make(generic T: type) -> Opt(T) { return Opt(T).None; }

fn UseConcrete() -> Opt(i32) { return Make(i32); }
//@dump-sem-ir-end

// --- shadowed_user_impl.carbon
library "[[@TEST_NAME]]";

choice Flag {
  Off,
  On
}

// sum_types.md:95-98 sanctions extending a choice with an out-of-line impl,
// but the custom-witness dispatch PRECEDES candidate-impl iteration
// (impl_lookup.cpp: "Only consider candidates when a custom witness didn't
// apply"), so this user `Core.Copy` impl is SHADOWED for choice selves: the
// copy below binds the synthesized primitive-copy `Copy.Op`, never `Op`
// declared here — the declared SF-1 consequence (fork/w075/plan.md review
// amendment 1), the same posture `Destroy` already has for choices. No
// diagnostic; deterministic.
impl Flag as Core.Copy {
  // `return self` is itself a value copy; it compiles without diagnostic and
  // keeps `self` used — the dump below pins which witness serves the call
  // site OUTSIDE the impl.
  fn Op(self) -> Self { return self; }
}

//@dump-sem-ir-begin
fn CopyIt(f: Flag) -> Flag { return f; }
//@dump-sem-ir-end

// CHECK:STDOUT: --- payload_free.carbon = $payload_free
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Flag: type = class_type @Flag [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %struct_type.discriminant: type = struct_type {.discriminant: %u1} [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %Flag.val.865: %Flag = struct_value (%int_0.97a) [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %Flag.val.df6: %Flag = struct_value (%int_1.5c2) [concrete]
// CHECK:STDOUT:   %.97d: Core.Form = init_form %Flag [concrete]
// CHECK:STDOUT:   %pattern_type.5bc: type = pattern_type %Flag [concrete]
// CHECK:STDOUT:   %return.param_patt.f50: %pattern_type.5bc = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.aa2: %pattern_type.5bc = return_slot_pattern %return.param_patt.f50, %Flag [concrete]
// CHECK:STDOUT:   %MakeOn.type: type = fn_type @MakeOn [concrete]
// CHECK:STDOUT:   %MakeOn: %MakeOn.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7f5: type = fn_type @Copy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.416: %Copy.WithSelf.Op.type.7f5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.bab: <witness> = custom_witness (%Copy.WithSelf.Op.416), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.ef9: %Copy.type = facet_value %Flag, (%custom_witness.bab) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.55d: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.ef9) [concrete]
// CHECK:STDOUT:   %.114: type = fn_type_with_self_type %Copy.WithSelf.Op.type.55d, %Copy.facet.ef9 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.bound.47a: <bound method> = bound_method %Flag.val.df6, %Copy.WithSelf.Op.416 [concrete]
// CHECK:STDOUT:   %RoundTrip.type: type = fn_type @RoundTrip [concrete]
// CHECK:STDOUT:   %RoundTrip: %RoundTrip.type = struct_value () [concrete]
// CHECK:STDOUT:   %f.patt: %pattern_type.5bc = ref_binding_pattern f [concrete]
// CHECK:STDOUT:   %f.var_patt: %pattern_type.5bc = var_pattern %f.patt [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.bound.085: <bound method> = bound_method %Flag.val.865, %Copy.WithSelf.Op.416 [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc17_3.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b66: %SubobjectDestroy.type = facet_value %u1, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b66) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e08: %Destroy.type = facet_value %u1, (%DestroyImpl.impl_witness.1e5, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.3: type = fn_type @SubobjectDestroy.WithSelf.Op.loc17_3.3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.3: %SubobjectDestroy.WithSelf.Op.type.6870fd.3 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.3: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.3), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.de0: %SubobjectDestroy.type = facet_value %Flag, (%custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.2ae: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.de0) [concrete]
// CHECK:STDOUT:   %Destroy.facet.6e8: %Destroy.type = facet_value %Flag, (%DestroyImpl.impl_witness.2ae, %custom_witness.b80ef6.3) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %MakeOn.decl: %MakeOn.type = fn_decl @MakeOn [concrete = constants.%MakeOn] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.5bc = out_param_pattern [concrete = constants.%return.param_patt.f50]
// CHECK:STDOUT:     %return.patt: %pattern_type.5bc = return_slot_pattern %return.param_patt, %Flag.ref.loc11_16 [concrete = constants.%return.patt.aa2]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Flag.ref.loc11_16: type = name_ref Flag, file.%Flag.decl [concrete = constants.%Flag]
// CHECK:STDOUT:     %.loc11_16.2: Core.Form = init_form %Flag.ref.loc11_16 [concrete = constants.%.97d]
// CHECK:STDOUT:     %return.param: ref %Flag = out_param call_param0
// CHECK:STDOUT:     %return: ref %Flag = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %RoundTrip.decl: %RoundTrip.type = fn_decl @RoundTrip [concrete = constants.%RoundTrip] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.5bc = out_param_pattern [concrete = constants.%return.param_patt.f50]
// CHECK:STDOUT:     %return.patt: %pattern_type.5bc = return_slot_pattern %return.param_patt, %Flag.ref.loc16 [concrete = constants.%return.patt.aa2]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Flag.ref.loc16: type = name_ref Flag, file.%Flag.decl [concrete = constants.%Flag]
// CHECK:STDOUT:     %.loc16_19.2: Core.Form = init_form %Flag.ref.loc16 [concrete = constants.%.97d]
// CHECK:STDOUT:     %return.param: ref %Flag = out_param call_param0
// CHECK:STDOUT:     %return: ref %Flag = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @MakeOn() -> out %return.param: %Flag {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Flag.ref.loc11_30: type = name_ref Flag, file.%Flag.decl [concrete = constants.%Flag]
// CHECK:STDOUT:   %On.ref: %Flag = name_ref On, @Flag.%On [concrete = constants.%Flag.val.df6]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0: %.114 = impl_witness_access constants.%custom_witness.bab, element0 [concrete = constants.%Copy.WithSelf.Op.416]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %On.ref, %impl.elem0 [concrete = constants.%Copy.WithSelf.Op.bound.47a]
// CHECK:STDOUT:   %.loc11_16.1: ref %Flag = splice_block %return.param {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call: init %Flag to %.loc11_16.1 = call %bound_method(%On.ref) [concrete = constants.%Flag.val.df6]
// CHECK:STDOUT:   return %Copy.WithSelf.Op.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @RoundTrip() -> out %return.param: %Flag {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %f.var: ref %Flag = var_storage %f.var_patt
// CHECK:STDOUT:   %Flag.ref.loc17_17: type = name_ref Flag, file.%Flag.decl [concrete = constants.%Flag]
// CHECK:STDOUT:   %Off.ref: %Flag = name_ref Off, @Flag.%Off [concrete = constants.%Flag.val.865]
// CHECK:STDOUT:   %impl.elem0.loc17: %.114 = impl_witness_access constants.%custom_witness.bab, element0 [concrete = constants.%Copy.WithSelf.Op.416]
// CHECK:STDOUT:   %bound_method.loc17: <bound method> = bound_method %Off.ref, %impl.elem0.loc17 [concrete = constants.%Copy.WithSelf.Op.bound.085]
// CHECK:STDOUT:   %.loc17_3.1: ref %Flag = splice_block %f.var {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call.loc17: init %Flag to %.loc17_3.1 = call %bound_method.loc17(%Off.ref) [concrete = constants.%Flag.val.865]
// CHECK:STDOUT:   assign %f.var, %Copy.WithSelf.Op.call.loc17
// CHECK:STDOUT:   %Flag.ref.loc17_10: type = name_ref Flag, file.%Flag.decl [concrete = constants.%Flag]
// CHECK:STDOUT:   %f: ref %Flag = wrapper_binding f, %f.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %f.patt: %pattern_type.5bc = ref_binding_pattern f [concrete = constants.%f.patt]
// CHECK:STDOUT:     %f.var_patt: %pattern_type.5bc = var_pattern %f.patt [concrete = constants.%f.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %f.ref.loc18: ref %Flag = name_ref f, %f
// CHECK:STDOUT:   %Flag.ref.loc18: type = name_ref Flag, file.%Flag.decl [concrete = constants.%Flag]
// CHECK:STDOUT:   %On.ref: %Flag = name_ref On, @Flag.%On [concrete = constants.%Flag.val.df6]
// CHECK:STDOUT:   %impl.elem0.loc18: %.114 = impl_witness_access constants.%custom_witness.bab, element0 [concrete = constants.%Copy.WithSelf.Op.416]
// CHECK:STDOUT:   %bound_method.loc18: <bound method> = bound_method %On.ref, %impl.elem0.loc18 [concrete = constants.%Copy.WithSelf.Op.bound.47a]
// CHECK:STDOUT:   %.loc18: ref %Flag = splice_block %f.ref.loc18 {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call.loc18: init %Flag to %.loc18 = call %bound_method.loc18(%On.ref) [concrete = constants.%Flag.val.df6]
// CHECK:STDOUT:   assign %f.ref.loc18, %Copy.WithSelf.Op.call.loc18
// CHECK:STDOUT:   %f.ref.loc19: ref %Flag = name_ref f, %f
// CHECK:STDOUT:   %.loc19: %Flag = acquire_value %f.ref.loc19
// CHECK:STDOUT:   %impl.elem0.loc19: %.114 = impl_witness_access constants.%custom_witness.bab, element0 [concrete = constants.%Copy.WithSelf.Op.416]
// CHECK:STDOUT:   %bound_method.loc19: <bound method> = bound_method %.loc19, %impl.elem0.loc19
// CHECK:STDOUT:   %.loc16_19.1: ref %Flag = splice_block %return.param {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call.loc19: init %Flag to %.loc16_19.1 = call %bound_method.loc19(%.loc19)
// CHECK:STDOUT:   %Destroy.facet.loc17_3.1: %Destroy.type = facet_value constants.%Flag, (constants.%DestroyImpl.impl_witness.2ae, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.6e8]
// CHECK:STDOUT:   %.loc17_3.2: %Destroy.type = converted constants.%Flag, %Destroy.facet.loc17_3.1 [concrete = constants.%Destroy.facet.6e8]
// CHECK:STDOUT:   %Destroy.facet.loc17_3.2: %Destroy.type = facet_value constants.%Flag, (constants.%DestroyImpl.impl_witness.2ae, constants.%custom_witness.b80ef6.3) [concrete = constants.%Destroy.facet.6e8]
// CHECK:STDOUT:   %.loc17_3.3: %Destroy.type = converted constants.%Flag, %Destroy.facet.loc17_3.2 [concrete = constants.%Destroy.facet.6e8]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%f.var)
// CHECK:STDOUT:   return %Copy.WithSelf.Op.call.loc19 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_3.1(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_3.2(%self.param: ref %struct_type.discriminant) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc17_3.1: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc17_3.1: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc17_3.2: %Destroy.type = converted constants.%u1, %Destroy.facet.loc17_3.1 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc17_3.2: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc17_3.3: %Destroy.type = converted constants.%u1, %Destroy.facet.loc17_3.2 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc17_3.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc17_3.3(%self.param: ref %Flag) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- doc_shape.carbon = $doc_shape
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Optional.type: type = parameterized_class_name_type @Optional [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Optional.generic: %Optional.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Optional.Some.type.433: type = fn_type @Optional.Some, @Optional(%T.67d) [symbolic]
// CHECK:STDOUT:   %Optional.Some.ab1: %Optional.Some.type.433 = struct_value () [symbolic]
// CHECK:STDOUT:   %int_0.5c6: Core.IntLiteral = int_value 0 [concrete]
// CHECK:STDOUT:   %To.fe9: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Optional.4ff: type = class_type @Optional, @Optional(%i32) [concrete]
// CHECK:STDOUT:   %.4fe: Core.Form = init_form %Optional.4ff [concrete]
// CHECK:STDOUT:   %pattern_type.9de: type = pattern_type %Optional.4ff [concrete]
// CHECK:STDOUT:   %return.param_patt.cec: %pattern_type.9de = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.d42: %pattern_type.9de = return_slot_pattern %return.param_patt.cec, %Optional.4ff [concrete]
// CHECK:STDOUT:   %DocShape.type: type = fn_type @DocShape [concrete]
// CHECK:STDOUT:   %DocShape: %DocShape.type = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.ece: type = custom_layout_type {size=4, align=4, .Some@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.023: type = struct_type {.discriminant: %u1, .payload: %.ece} [concrete]
// CHECK:STDOUT:   %Optional.Some.type.ff7: type = fn_type @Optional.Some, @Optional(%i32) [concrete]
// CHECK:STDOUT:   %Optional.Some.fb2: %Optional.Some.type.ff7 = struct_value () [concrete]
// CHECK:STDOUT:   %uninit.96b: %.ece = uninitialized_value [concrete]
// CHECK:STDOUT:   %Optional.val.067: %Optional.4ff = struct_value (%int_1.5c2, %uninit.96b) [concrete]
// CHECK:STDOUT:   %my_opt.patt: %pattern_type.9de = ref_binding_pattern my_opt [concrete]
// CHECK:STDOUT:   %my_opt.var_patt: %pattern_type.9de = var_pattern %my_opt.patt [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7f5: type = fn_type @Copy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.416: %Copy.WithSelf.Op.type.7f5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.bab: <witness> = custom_witness (%Copy.WithSelf.Op.416), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.e40: %Copy.type = facet_value %Optional.4ff, (%custom_witness.bab) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f89: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.e40) [concrete]
// CHECK:STDOUT:   %.2b8: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f89, %Copy.facet.e40 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.bound: <bound method> = bound_method %Optional.val.067, %Copy.WithSelf.Op.416 [concrete]
// CHECK:STDOUT:   %int_42.20e: Core.IntLiteral = int_value 42 [concrete]
// CHECK:STDOUT:   %Optional.Some.specific_fn: <specific function> = specific_function %Optional.Some.fb2, @Optional.Some(%i32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To.fe9) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet.fc6: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet.fc6) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet.fc6 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert.2, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.81c: <bound method> = bound_method %int_42.20e, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.98e: <bound method> = bound_method %int_42.20e, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8 [concrete]
// CHECK:STDOUT:   %int_42.db5: %i32 = int_value 42 [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.1: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_3.1 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.1: %SubobjectDestroy.WithSelf.Op.type.6870fd.1 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.1: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.1), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_3.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.49a: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.077: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.49a) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c2b: %Destroy.type = facet_value %i32, (%DestroyImpl.impl_witness.077, %custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.4: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_3.4 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.4: %SubobjectDestroy.WithSelf.Op.type.6870fd.4 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.4: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.4), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.af1: %SubobjectDestroy.type = facet_value %.ece, (%custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.271: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.af1) [concrete]
// CHECK:STDOUT:   %Destroy.facet.586: %Destroy.type = facet_value %.ece, (%DestroyImpl.impl_witness.271, %custom_witness.b80ef6.4) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b66: %SubobjectDestroy.type = facet_value %u1, (%custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.1e5: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b66) [concrete]
// CHECK:STDOUT:   %Destroy.facet.e08: %Destroy.type = facet_value %u1, (%DestroyImpl.impl_witness.1e5, %custom_witness.b80ef6.1) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.6: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_3.6 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.6: %SubobjectDestroy.WithSelf.Op.type.6870fd.6 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.6: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.6), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.71b: %SubobjectDestroy.type = facet_value %Optional.4ff, (%custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.424: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.71b) [concrete]
// CHECK:STDOUT:   %Destroy.facet.c78: %Destroy.type = facet_value %Optional.4ff, (%DestroyImpl.impl_witness.424, %custom_witness.b80ef6.6) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generated {
// CHECK:STDOUT:   %Optional.Some.decl: @Optional.%Optional.Some.type (%Optional.Some.type.433) = fn_decl @Optional.Some [symbolic = @Optional.%Optional.Some (constants.%Optional.Some.ab1)] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %DocShape.decl: %DocShape.type = fn_decl @DocShape [concrete = constants.%DocShape] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.9de = out_param_pattern [concrete = constants.%return.param_patt.cec]
// CHECK:STDOUT:     %return.patt: %pattern_type.9de = return_slot_pattern %return.param_patt, %Optional.loc13 [concrete = constants.%return.patt.d42]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Optional.ref.loc13: %Optional.type = name_ref Optional, file.%Optional.decl [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %i32.loc13: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %Optional.loc13: type = class_type @Optional, @Optional(constants.%i32) [concrete = constants.%Optional.4ff]
// CHECK:STDOUT:     %.loc13_30.2: Core.Form = init_form %Optional.loc13 [concrete = constants.%.4fe]
// CHECK:STDOUT:     %return.param: ref %Optional.4ff = out_param call_param0
// CHECK:STDOUT:     %return: ref %Optional.4ff = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @DocShape() -> out %return.param: %Optional.4ff {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %my_opt.var: ref %Optional.4ff = var_storage %my_opt.var_patt
// CHECK:STDOUT:   %Optional.ref.loc14_31: %Optional.type = name_ref Optional, file.%Optional.decl [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %i32.loc14_40: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Optional.loc14_43: type = class_type @Optional, @Optional(constants.%i32) [concrete = constants.%Optional.4ff]
// CHECK:STDOUT:   %.loc14_44: %Optional.4ff = specific_constant @Optional.%None, @Optional(constants.%i32) [concrete = constants.%Optional.val.067]
// CHECK:STDOUT:   %None.ref.loc14: %Optional.4ff = name_ref None, %.loc14_44 [concrete = constants.%Optional.val.067]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0.loc14: %.2b8 = impl_witness_access constants.%custom_witness.bab, element0 [concrete = constants.%Copy.WithSelf.Op.416]
// CHECK:STDOUT:   %bound_method.loc14: <bound method> = bound_method %None.ref.loc14, %impl.elem0.loc14 [concrete = constants.%Copy.WithSelf.Op.bound]
// CHECK:STDOUT:   %.loc14_3.1: ref %Optional.4ff = splice_block %my_opt.var {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call.loc14: init %Optional.4ff to %.loc14_3.1 = call %bound_method.loc14(%None.ref.loc14) [concrete = constants.%Optional.val.067]
// CHECK:STDOUT:   assign %my_opt.var, %Copy.WithSelf.Op.call.loc14
// CHECK:STDOUT:   %.loc14_27: type = splice_block %Optional.loc14_27 [concrete = constants.%Optional.4ff] {
// CHECK:STDOUT:     %Optional.ref.loc14_15: %Optional.type = name_ref Optional, file.%Optional.decl [concrete = constants.%Optional.generic]
// CHECK:STDOUT:     %i32.loc14_24: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %Optional.loc14_27: type = class_type @Optional, @Optional(constants.%i32) [concrete = constants.%Optional.4ff]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %my_opt: ref %Optional.4ff = wrapper_binding my_opt, %my_opt.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %my_opt.patt: %pattern_type.9de = ref_binding_pattern my_opt [concrete = constants.%my_opt.patt]
// CHECK:STDOUT:     %my_opt.var_patt: %pattern_type.9de = var_pattern %my_opt.patt [concrete = constants.%my_opt.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %my_opt.ref.loc15: ref %Optional.4ff = name_ref my_opt, %my_opt
// CHECK:STDOUT:   %Optional.ref.loc15: %Optional.type = name_ref Optional, file.%Optional.decl [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %i32.loc15: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Optional.loc15: type = class_type @Optional, @Optional(constants.%i32) [concrete = constants.%Optional.4ff]
// CHECK:STDOUT:   %.loc15_25: %Optional.Some.type.ff7 = specific_constant generated.%Optional.Some.decl, @Optional(constants.%i32) [concrete = constants.%Optional.Some.fb2]
// CHECK:STDOUT:   %Some.ref: %Optional.Some.type.ff7 = name_ref Some, %.loc15_25 [concrete = constants.%Optional.Some.fb2]
// CHECK:STDOUT:   %int_42: Core.IntLiteral = int_value 42 [concrete = constants.%int_42.20e]
// CHECK:STDOUT:   %Optional.Some.specific_fn: <specific function> = specific_function %Some.ref, @Optional.Some(constants.%i32) [concrete = constants.%Optional.Some.specific_fn]
// CHECK:STDOUT:   %.loc15_3: ref %Optional.4ff = splice_block %my_opt.ref.loc15 {}
// CHECK:STDOUT:   %impl.elem0.loc15: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc15_31.1: <bound method> = bound_method %int_42, %impl.elem0.loc15 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.81c]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0.loc15, @Core.IntLiteral.as.ImplicitAs.impl.Convert.2(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn.5d8]
// CHECK:STDOUT:   %bound_method.loc15_31.2: <bound method> = bound_method %int_42, %specific_fn [concrete = constants.%bound_method.98e]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc15_31.2(%int_42) [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %.loc15_31.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %.loc15_31.2: %i32 = converted %int_42, %.loc15_31.1 [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %Optional.Some.call: init %Optional.4ff to %.loc15_3 = call %Optional.Some.specific_fn(%.loc15_31.2)
// CHECK:STDOUT:   assign %my_opt.ref.loc15, %Optional.Some.call
// CHECK:STDOUT:   %my_opt.ref.loc18: ref %Optional.4ff = name_ref my_opt, %my_opt
// CHECK:STDOUT:   %Optional.ref.loc18: %Optional.type = name_ref Optional, file.%Optional.decl [concrete = constants.%Optional.generic]
// CHECK:STDOUT:   %i32.loc18: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Optional.loc18: type = class_type @Optional, @Optional(constants.%i32) [concrete = constants.%Optional.4ff]
// CHECK:STDOUT:   %.loc18_25: %Optional.4ff = specific_constant @Optional.%None, @Optional(constants.%i32) [concrete = constants.%Optional.val.067]
// CHECK:STDOUT:   %None.ref.loc18: %Optional.4ff = name_ref None, %.loc18_25 [concrete = constants.%Optional.val.067]
// CHECK:STDOUT:   %impl.elem0.loc18: %.2b8 = impl_witness_access constants.%custom_witness.bab, element0 [concrete = constants.%Copy.WithSelf.Op.416]
// CHECK:STDOUT:   %bound_method.loc18: <bound method> = bound_method %None.ref.loc18, %impl.elem0.loc18 [concrete = constants.%Copy.WithSelf.Op.bound]
// CHECK:STDOUT:   %.loc18_3: ref %Optional.4ff = splice_block %my_opt.ref.loc18 {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call.loc18: init %Optional.4ff to %.loc18_3 = call %bound_method.loc18(%None.ref.loc18) [concrete = constants.%Optional.val.067]
// CHECK:STDOUT:   assign %my_opt.ref.loc18, %Copy.WithSelf.Op.call.loc18
// CHECK:STDOUT:   %my_opt.ref.loc19: ref %Optional.4ff = name_ref my_opt, %my_opt
// CHECK:STDOUT:   %.loc19: %Optional.4ff = acquire_value %my_opt.ref.loc19
// CHECK:STDOUT:   %impl.elem0.loc19: %.2b8 = impl_witness_access constants.%custom_witness.bab, element0 [concrete = constants.%Copy.WithSelf.Op.416]
// CHECK:STDOUT:   %bound_method.loc19: <bound method> = bound_method %.loc19, %impl.elem0.loc19
// CHECK:STDOUT:   %.loc13_30.1: ref %Optional.4ff = splice_block %return.param {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call.loc19: init %Optional.4ff to %.loc13_30.1 = call %bound_method.loc19(%.loc19)
// CHECK:STDOUT:   %Destroy.facet.loc14_3.1: %Destroy.type = facet_value constants.%Optional.4ff, (constants.%DestroyImpl.impl_witness.424, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.c78]
// CHECK:STDOUT:   %.loc14_3.2: %Destroy.type = converted constants.%Optional.4ff, %Destroy.facet.loc14_3.1 [concrete = constants.%Destroy.facet.c78]
// CHECK:STDOUT:   %Destroy.facet.loc14_3.2: %Destroy.type = facet_value constants.%Optional.4ff, (constants.%DestroyImpl.impl_witness.424, constants.%custom_witness.b80ef6.6) [concrete = constants.%Destroy.facet.c78]
// CHECK:STDOUT:   %.loc14_3.3: %Destroy.type = converted constants.%Optional.4ff, %Destroy.facet.loc14_3.2 [concrete = constants.%Destroy.facet.c78]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%my_opt.var)
// CHECK:STDOUT:   return %Copy.WithSelf.Op.call.loc19 to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_3.1(%self.param: ref %u1) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_3.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_3.3(%self.param: ref %tuple.type.294) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %int_0: Core.IntLiteral = int_value 0 [concrete = constants.%int_0.5c6]
// CHECK:STDOUT:   %tuple.elem0: ref %i32 = tuple_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc14_3.1: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc14_3.1: %Destroy.type = converted constants.%i32, %Destroy.facet.loc14_3.1 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %Destroy.facet.loc14_3.2: %Destroy.type = facet_value constants.%i32, (constants.%DestroyImpl.impl_witness.077, constants.%custom_witness.b80ef6.2) [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   %.loc14_3.2: %Destroy.type = converted constants.%i32, %Destroy.facet.loc14_3.2 [concrete = constants.%Destroy.facet.c2b]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%tuple.elem0)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_3.4(%self.param: ref %.ece) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_3.5(%self.param: ref %struct_type.discriminant.payload.023) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc14_3.1: ref %.ece = struct_access %self.param, element1
// CHECK:STDOUT:   %Destroy.facet.loc14_3.1: %Destroy.type = facet_value constants.%.ece, (constants.%DestroyImpl.impl_witness.271, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.586]
// CHECK:STDOUT:   %.loc14_3.2: %Destroy.type = converted constants.%.ece, %Destroy.facet.loc14_3.1 [concrete = constants.%Destroy.facet.586]
// CHECK:STDOUT:   %Destroy.facet.loc14_3.2: %Destroy.type = facet_value constants.%.ece, (constants.%DestroyImpl.impl_witness.271, constants.%custom_witness.b80ef6.4) [concrete = constants.%Destroy.facet.586]
// CHECK:STDOUT:   %.loc14_3.3: %Destroy.type = converted constants.%.ece, %Destroy.facet.loc14_3.2 [concrete = constants.%Destroy.facet.586]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc14_3.1: init %empty_tuple.type = call %SelfDestruct.specific_fn.1(%.loc14_3.1)
// CHECK:STDOUT:   %.loc14_3.4: ref %u1 = struct_access %self.param, element0
// CHECK:STDOUT:   %Destroy.facet.loc14_3.3: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc14_3.5: %Destroy.type = converted constants.%u1, %Destroy.facet.loc14_3.3 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %Destroy.facet.loc14_3.4: %Destroy.type = facet_value constants.%u1, (constants.%DestroyImpl.impl_witness.1e5, constants.%custom_witness.b80ef6.1) [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   %.loc14_3.6: %Destroy.type = converted constants.%u1, %Destroy.facet.loc14_3.4 [concrete = constants.%Destroy.facet.e08]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call.loc14_3.2: init %empty_tuple.type = call %SelfDestruct.specific_fn.2(%.loc14_3.4)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_3.6(%self.param: ref %Optional.4ff) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- payload_free_of_payload_choice.carbon = $payload_free_of_payload_choice
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Pair.type: type = parameterized_class_name_type @Pair [concrete]
// CHECK:STDOUT:   %Pair.generic: %Pair.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %Pair.e38: type = class_type @Pair, @Pair(%i64) [concrete]
// CHECK:STDOUT:   %.90f: Core.Form = init_form %Pair.e38 [concrete]
// CHECK:STDOUT:   %pattern_type.6b2: type = pattern_type %Pair.e38 [concrete]
// CHECK:STDOUT:   %return.param_patt.092: %pattern_type.6b2 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.e8d: %pattern_type.6b2 = return_slot_pattern %return.param_patt.092, %Pair.e38 [concrete]
// CHECK:STDOUT:   %MakeNeither.type: type = fn_type @MakeNeither [concrete]
// CHECK:STDOUT:   %MakeNeither: %MakeNeither.type = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.fc1: type = tuple_type (%i64, %i64) [concrete]
// CHECK:STDOUT:   %.d43: type = custom_layout_type {size=16, align=8, .Both@0: %tuple.type.fc1} [concrete]
// CHECK:STDOUT:   %uninit.1e4: %.d43 = uninitialized_value [concrete]
// CHECK:STDOUT:   %Pair.val.34a: %Pair.e38 = struct_value (%int_1.5c2, %uninit.1e4) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7f5: type = fn_type @Copy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.416: %Copy.WithSelf.Op.type.7f5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.bab: <witness> = custom_witness (%Copy.WithSelf.Op.416), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.e3b: %Copy.type = facet_value %Pair.e38, (%custom_witness.bab) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.706: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.e3b) [concrete]
// CHECK:STDOUT:   %.3e5: type = fn_type_with_self_type %Copy.WithSelf.Op.type.706, %Copy.facet.e3b [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.bound: <bound method> = bound_method %Pair.val.34a, %Copy.WithSelf.Op.416 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %MakeNeither.decl: %MakeNeither.type = fn_decl @MakeNeither [concrete = constants.%MakeNeither] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.6b2 = out_param_pattern [concrete = constants.%return.param_patt.092]
// CHECK:STDOUT:     %return.patt: %pattern_type.6b2 = return_slot_pattern %return.param_patt, %Pair.loc13_29 [concrete = constants.%return.patt.e8d]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Pair.ref.loc13_21: %Pair.type = name_ref Pair, file.%Pair.decl [concrete = constants.%Pair.generic]
// CHECK:STDOUT:     %i64.loc13_26: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:     %Pair.loc13_29: type = class_type @Pair, @Pair(constants.%i64) [concrete = constants.%Pair.e38]
// CHECK:STDOUT:     %.loc13_29.2: Core.Form = init_form %Pair.loc13_29 [concrete = constants.%.90f]
// CHECK:STDOUT:     %return.param: ref %Pair.e38 = out_param call_param0
// CHECK:STDOUT:     %return: ref %Pair.e38 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @MakeNeither() -> out %return.param: %Pair.e38 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Pair.ref.loc13_40: %Pair.type = name_ref Pair, file.%Pair.decl [concrete = constants.%Pair.generic]
// CHECK:STDOUT:   %i64.loc13_45: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %Pair.loc13_48: type = class_type @Pair, @Pair(constants.%i64) [concrete = constants.%Pair.e38]
// CHECK:STDOUT:   %.loc13_49: %Pair.e38 = specific_constant @Pair.%Neither, @Pair(constants.%i64) [concrete = constants.%Pair.val.34a]
// CHECK:STDOUT:   %Neither.ref: %Pair.e38 = name_ref Neither, %.loc13_49 [concrete = constants.%Pair.val.34a]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0: %.3e5 = impl_witness_access constants.%custom_witness.bab, element0 [concrete = constants.%Copy.WithSelf.Op.416]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %Neither.ref, %impl.elem0 [concrete = constants.%Copy.WithSelf.Op.bound]
// CHECK:STDOUT:   %.loc13_29.1: ref %Pair.e38 = splice_block %return.param {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call: init %Pair.e38 to %.loc13_29.1 = call %bound_method(%Neither.ref) [concrete = constants.%Pair.val.34a]
// CHECK:STDOUT:   return %Copy.WithSelf.Op.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- boundary.carbon = $boundary
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Flag: type = class_type @Flag [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %int_0.97a: %u1 = int_value 0 [concrete]
// CHECK:STDOUT:   %Flag.val.865: %Flag = struct_value (%int_0.97a) [concrete]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %Flag.val.df6: %Flag = struct_value (%int_1.5c2) [concrete]
// CHECK:STDOUT:   %pattern_type.5bc: type = pattern_type %Flag [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %Take.type: type = fn_type @Take [concrete]
// CHECK:STDOUT:   %Take: %Take.type = struct_value () [concrete]
// CHECK:STDOUT:   %flag.patt: %pattern_type.5bc = value_binding_pattern flag [concrete]
// CHECK:STDOUT:   %PassByValue.type: type = fn_type @PassByValue [concrete]
// CHECK:STDOUT:   %PassByValue: %PassByValue.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Flag.ref: type = name_ref Flag, %Flag.decl [concrete = constants.%Flag]
// CHECK:STDOUT:   %flag: %Flag = wrapper_binding flag, @__global_init.%On.ref
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %flag.patt: %pattern_type.5bc = value_binding_pattern flag [concrete = constants.%flag.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %PassByValue.decl: %PassByValue.type = fn_decl @PassByValue [concrete = constants.%PassByValue] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc16: Core.Form = init_form %i32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @PassByValue() -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Take.ref: %Take.type = name_ref Take, file.%Take.decl [concrete = constants.%Take]
// CHECK:STDOUT:   %Flag.ref: type = name_ref Flag, file.%Flag.decl [concrete = constants.%Flag]
// CHECK:STDOUT:   %Off.ref: %Flag = name_ref Off, @Flag.%Off [concrete = constants.%Flag.val.865]
// CHECK:STDOUT:   %Take.call: init %i32 = call %Take.ref(%Off.ref)
// CHECK:STDOUT:   return %Take.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @__global_init() {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Flag.ref: type = name_ref Flag, file.%Flag.decl [concrete = constants.%Flag]
// CHECK:STDOUT:   %On.ref: %Flag = name_ref On, @Flag.%On [concrete = constants.%Flag.val.df6]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic.carbon = $generic
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.9a5: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.3a0: %pattern_type.9a5 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Opt.type: type = parameterized_class_name_type @Opt [concrete]
// CHECK:STDOUT:   %Opt.generic: %Opt.type = struct_value () [concrete]
// CHECK:STDOUT:   %Opt.d9a: type = class_type @Opt, @Opt(%T.67d) [symbolic]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %u1: type = class_type @UInt, @UInt(%int_1.5b8) [concrete]
// CHECK:STDOUT:   %tuple.type.026: type = tuple_type (%T.67d) [symbolic]
// CHECK:STDOUT:   %.a2d: type = custom_layout_type {size=0, align=0, .Some@0: %tuple.type.026} [symbolic]
// CHECK:STDOUT:   %.497: Core.Form = init_form %Opt.d9a [symbolic]
// CHECK:STDOUT:   %pattern_type.b4c: type = pattern_type %Opt.d9a [symbolic]
// CHECK:STDOUT:   %return.param_patt.640: %pattern_type.b4c = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.931: %pattern_type.b4c = return_slot_pattern %return.param_patt.640, %Opt.d9a [symbolic]
// CHECK:STDOUT:   %require_complete.3e1: <witness> = require_complete_type %Opt.d9a [symbolic]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %uninit.37a: %.a2d = uninitialized_value [symbolic]
// CHECK:STDOUT:   %int_1.5c2: %u1 = int_value 1 [concrete]
// CHECK:STDOUT:   %Opt.val.ae4: %Opt.d9a = struct_value (%int_1.5c2, %uninit.37a) [symbolic]
// CHECK:STDOUT:   %Make.type: type = fn_type @Make [concrete]
// CHECK:STDOUT:   %Make: %Make.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.9e0: <witness> = lookup_impl_witness %Opt.d9a, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet.d3d: %Copy.type = facet_value %Opt.d9a, (%Copy.lookup_impl_witness.9e0) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.db7: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.d3d) [symbolic]
// CHECK:STDOUT:   %.c5d: type = fn_type_with_self_type %Copy.WithSelf.Op.type.db7, %Copy.facet.d3d [symbolic]
// CHECK:STDOUT:   %impl.elem0.e6c: %.c5d = impl_witness_access %Copy.lookup_impl_witness.9e0, element0 [symbolic]
// CHECK:STDOUT:   %bound_method.5cc: <bound method> = bound_method %Opt.val.ae4, %impl.elem0.e6c [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.94a: <specific function> = specific_impl_function %impl.elem0.e6c, @Copy.WithSelf.Op.1(%Copy.facet.d3d) [symbolic]
// CHECK:STDOUT:   %bound_method.d25: <bound method> = bound_method %Opt.val.ae4, %specific_impl_fn.94a [symbolic]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Opt.90b: type = class_type @Opt, @Opt(%i32) [concrete]
// CHECK:STDOUT:   %.26f: Core.Form = init_form %Opt.90b [concrete]
// CHECK:STDOUT:   %pattern_type.52f: type = pattern_type %Opt.90b [concrete]
// CHECK:STDOUT:   %return.param_patt.b9f: %pattern_type.52f = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.d30: %pattern_type.52f = return_slot_pattern %return.param_patt.b9f, %Opt.90b [concrete]
// CHECK:STDOUT:   %UseConcrete.type: type = fn_type @UseConcrete [concrete]
// CHECK:STDOUT:   %UseConcrete: %UseConcrete.type = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.294: type = tuple_type (%i32) [concrete]
// CHECK:STDOUT:   %.ece: type = custom_layout_type {size=4, align=4, .Some@0: %tuple.type.294} [concrete]
// CHECK:STDOUT:   %struct_type.discriminant.payload.023: type = struct_type {.discriminant: %u1, .payload: %.ece} [concrete]
// CHECK:STDOUT:   %complete_type.fa8: <witness> = complete_type_witness %struct_type.discriminant.payload.023 [concrete]
// CHECK:STDOUT:   %uninit.96b: %.ece = uninitialized_value [concrete]
// CHECK:STDOUT:   %Opt.val.306: %Opt.90b = struct_value (%int_1.5c2, %uninit.96b) [concrete]
// CHECK:STDOUT:   %Make.specific_fn: <specific function> = specific_function %Make, @Make(%i32) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7f5: type = fn_type @Copy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.416: %Copy.WithSelf.Op.type.7f5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.bab: <witness> = custom_witness (%Copy.WithSelf.Op.416), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.329: %Copy.type = facet_value %Opt.90b, (%custom_witness.bab) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.84b: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.329) [concrete]
// CHECK:STDOUT:   %.9a2: type = fn_type_with_self_type %Copy.WithSelf.Op.type.84b, %Copy.facet.329 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.bound: <bound method> = bound_method %Opt.val.306, %Copy.WithSelf.Op.416 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Make.decl: %Make.type = fn_decl @Make [concrete = constants.%Make] {
// CHECK:STDOUT:     %T.patt.loc13_18.1: %pattern_type.9a5 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc13_18.2 (constants.%T.patt.3a0)]
// CHECK:STDOUT:     %return.param_patt.loc13_34.1: @Make.%pattern_type (%pattern_type.b4c) = out_param_pattern [symbolic = %return.param_patt.loc13_34.2 (constants.%return.param_patt.640)]
// CHECK:STDOUT:     %return.patt.loc13_26.1: @Make.%pattern_type (%pattern_type.b4c) = return_slot_pattern %return.param_patt.loc13_34.1, %Opt.loc13_34.2 [symbolic = %return.patt.loc13_26.2 (constants.%return.patt.931)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Opt.ref.loc13_29: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:     %T.ref.loc13_33: type = name_ref T, %T.loc13_18.2 [symbolic = %T.loc13_18.1 (constants.%T.67d)]
// CHECK:STDOUT:     %Opt.loc13_34.2: type = class_type @Opt, @Opt(constants.%T.67d) [symbolic = %Opt.loc13_34.1 (constants.%Opt.d9a)]
// CHECK:STDOUT:     %.loc13_34.3: Core.Form = init_form %Opt.loc13_34.2 [symbolic = %.loc13_34.2 (constants.%.497)]
// CHECK:STDOUT:     %.loc13_20.1: type = splice_block %.loc13_20.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc13_20.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc13_18.2: type = symbolic_binding T, 0 [symbolic = %T.loc13_18.1 (constants.%T.67d)]
// CHECK:STDOUT:     %return.param: ref @Make.%Opt.loc13_34.1 (%Opt.d9a) = out_param call_param0
// CHECK:STDOUT:     %return: ref @Make.%Opt.loc13_34.1 (%Opt.d9a) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %UseConcrete.decl: %UseConcrete.type = fn_decl @UseConcrete [concrete = constants.%UseConcrete] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.52f = out_param_pattern [concrete = constants.%return.param_patt.b9f]
// CHECK:STDOUT:     %return.patt: %pattern_type.52f = return_slot_pattern %return.param_patt, %Opt [concrete = constants.%return.patt.d30]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Opt.ref: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:     %i32.loc15_25: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %Opt: type = class_type @Opt, @Opt(constants.%i32) [concrete = constants.%Opt.90b]
// CHECK:STDOUT:     %.loc15_28.2: Core.Form = init_form %Opt [concrete = constants.%.26f]
// CHECK:STDOUT:     %return.param: ref %Opt.90b = out_param call_param0
// CHECK:STDOUT:     %return: ref %Opt.90b = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Make(%T.loc13_18.2: type) {
// CHECK:STDOUT:   %T.patt.loc13_18.2: %pattern_type.9a5 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc13_18.2 (constants.%T.patt.3a0)]
// CHECK:STDOUT:   %T.loc13_18.1: type = symbolic_binding T, 0 [symbolic = %T.loc13_18.1 (constants.%T.67d)]
// CHECK:STDOUT:   %Opt.loc13_34.1: type = class_type @Opt, @Opt(%T.loc13_18.1) [symbolic = %Opt.loc13_34.1 (constants.%Opt.d9a)]
// CHECK:STDOUT:   %.loc13_34.2: Core.Form = init_form %Opt.loc13_34.1 [symbolic = %.loc13_34.2 (constants.%.497)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %Opt.loc13_34.1 [symbolic = %pattern_type (constants.%pattern_type.b4c)]
// CHECK:STDOUT:   %return.param_patt.loc13_34.2: @Make.%pattern_type (%pattern_type.b4c) = out_param_pattern [symbolic = %return.param_patt.loc13_34.2 (constants.%return.param_patt.640)]
// CHECK:STDOUT:   %return.patt.loc13_26.2: @Make.%pattern_type (%pattern_type.b4c) = return_slot_pattern %return.param_patt.loc13_34.2, %Opt.loc13_34.1 [symbolic = %return.patt.loc13_26.2 (constants.%return.patt.931)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %Opt.loc13_34.1 [symbolic = %require_complete (constants.%require_complete.3e1)]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (%T.loc13_18.1) [symbolic = %tuple.type (constants.%tuple.type.026)]
// CHECK:STDOUT:   %.loc13_51.4: type = custom_layout_type {size=0, align=0, .Some@0: @Make.%tuple.type (%tuple.type.026)} [symbolic = %.loc13_51.4 (constants.%.a2d)]
// CHECK:STDOUT:   %uninit: @Make.%.loc13_51.4 (%.a2d) = uninitialized_value [symbolic = %uninit (constants.%uninit.37a)]
// CHECK:STDOUT:   %Opt.val: @Make.%Opt.loc13_34.1 (%Opt.d9a) = struct_value (constants.%int_1.5c2, %uninit) [symbolic = %Opt.val (constants.%Opt.val.ae4)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %Opt.loc13_34.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.9e0)]
// CHECK:STDOUT:   %Copy.facet.loc13_51.3: %Copy.type = facet_value %Opt.loc13_34.1, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet.loc13_51.3 (constants.%Copy.facet.d3d)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.loc13_51.3) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.db7)]
// CHECK:STDOUT:   %.loc13_51.5: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet.loc13_51.3 [symbolic = %.loc13_51.5 (constants.%.c5d)]
// CHECK:STDOUT:   %impl.elem0.loc13_51.2: @Make.%.loc13_51.5 (%.c5d) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc13_51.2 (constants.%impl.elem0.e6c)]
// CHECK:STDOUT:   %bound_method.loc13_51.3: <bound method> = bound_method %Opt.val, %impl.elem0.loc13_51.2 [symbolic = %bound_method.loc13_51.3 (constants.%bound_method.5cc)]
// CHECK:STDOUT:   %specific_impl_fn.loc13_51.2: <specific function> = specific_impl_function %impl.elem0.loc13_51.2, @Copy.WithSelf.Op.1(%Copy.facet.loc13_51.3) [symbolic = %specific_impl_fn.loc13_51.2 (constants.%specific_impl_fn.94a)]
// CHECK:STDOUT:   %bound_method.loc13_51.4: <bound method> = bound_method %Opt.val, %specific_impl_fn.loc13_51.2 [symbolic = %bound_method.loc13_51.4 (constants.%bound_method.d25)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn() -> out %return.param: @Make.%Opt.loc13_34.1 (%Opt.d9a) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %Opt.ref.loc13_45: %Opt.type = name_ref Opt, file.%Opt.decl [concrete = constants.%Opt.generic]
// CHECK:STDOUT:     %T.ref.loc13_49: type = name_ref T, %T.loc13_18.2 [symbolic = %T.loc13_18.1 (constants.%T.67d)]
// CHECK:STDOUT:     %Opt.loc13_50: type = class_type @Opt, @Opt(constants.%T.67d) [symbolic = %Opt.loc13_34.1 (constants.%Opt.d9a)]
// CHECK:STDOUT:     %.loc13_51.1: @Make.%Opt.loc13_34.1 (%Opt.d9a) = specific_constant @Opt.%None, @Opt(constants.%T.67d) [symbolic = %Opt.val (constants.%Opt.val.ae4)]
// CHECK:STDOUT:     %None.ref: @Make.%Opt.loc13_34.1 (%Opt.d9a) = name_ref None, %.loc13_51.1 [symbolic = %Opt.val (constants.%Opt.val.ae4)]
// CHECK:STDOUT:     %impl.elem0.loc13_51.1: @Make.%.loc13_51.5 (%.c5d) = impl_witness_access constants.%Copy.lookup_impl_witness.9e0, element0 [symbolic = %impl.elem0.loc13_51.2 (constants.%impl.elem0.e6c)]
// CHECK:STDOUT:     %bound_method.loc13_51.1: <bound method> = bound_method %None.ref, %impl.elem0.loc13_51.1 [symbolic = %bound_method.loc13_51.3 (constants.%bound_method.5cc)]
// CHECK:STDOUT:     %Copy.facet.loc13_51.1: %Copy.type = facet_value constants.%Opt.d9a, (constants.%Copy.lookup_impl_witness.9e0) [symbolic = %Copy.facet.loc13_51.3 (constants.%Copy.facet.d3d)]
// CHECK:STDOUT:     %.loc13_51.2: %Copy.type = converted constants.%Opt.d9a, %Copy.facet.loc13_51.1 [symbolic = %Copy.facet.loc13_51.3 (constants.%Copy.facet.d3d)]
// CHECK:STDOUT:     %Copy.facet.loc13_51.2: %Copy.type = facet_value constants.%Opt.d9a, (constants.%Copy.lookup_impl_witness.9e0) [symbolic = %Copy.facet.loc13_51.3 (constants.%Copy.facet.d3d)]
// CHECK:STDOUT:     %.loc13_51.3: %Copy.type = converted constants.%Opt.d9a, %Copy.facet.loc13_51.2 [symbolic = %Copy.facet.loc13_51.3 (constants.%Copy.facet.d3d)]
// CHECK:STDOUT:     %specific_impl_fn.loc13_51.1: <specific function> = specific_impl_function %impl.elem0.loc13_51.1, @Copy.WithSelf.Op.1(constants.%Copy.facet.d3d) [symbolic = %specific_impl_fn.loc13_51.2 (constants.%specific_impl_fn.94a)]
// CHECK:STDOUT:     %bound_method.loc13_51.2: <bound method> = bound_method %None.ref, %specific_impl_fn.loc13_51.1 [symbolic = %bound_method.loc13_51.4 (constants.%bound_method.d25)]
// CHECK:STDOUT:     %.loc13_34.1: ref @Make.%Opt.loc13_34.1 (%Opt.d9a) = splice_block %return.param {}
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @Make.%Opt.loc13_34.1 (%Opt.d9a) to %.loc13_34.1 = call %bound_method.loc13_51.2(%None.ref)
// CHECK:STDOUT:     return %Copy.WithSelf.Op.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @UseConcrete() -> out %return.param: %Opt.90b {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Make.ref: %Make.type = name_ref Make, file.%Make.decl [concrete = constants.%Make]
// CHECK:STDOUT:   %i32.loc15_44: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %Make.specific_fn: <specific function> = specific_function %Make.ref, @Make(constants.%i32) [concrete = constants.%Make.specific_fn]
// CHECK:STDOUT:   %.loc15_28.1: ref %Opt.90b = splice_block %return.param {}
// CHECK:STDOUT:   %Make.call: init %Opt.90b to %.loc15_28.1 = call %Make.specific_fn()
// CHECK:STDOUT:   return %Make.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Make(constants.%T.67d) {
// CHECK:STDOUT:   %T.patt.loc13_18.2 => constants.%T.patt.3a0
// CHECK:STDOUT:   %T.loc13_18.1 => constants.%T.67d
// CHECK:STDOUT:   %Opt.loc13_34.1 => constants.%Opt.d9a
// CHECK:STDOUT:   %.loc13_34.2 => constants.%.497
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.b4c
// CHECK:STDOUT:   %return.param_patt.loc13_34.2 => constants.%return.param_patt.640
// CHECK:STDOUT:   %return.patt.loc13_26.2 => constants.%return.patt.931
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Make(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc13_18.2 => constants.%T.patt.3a0
// CHECK:STDOUT:   %T.loc13_18.1 => constants.%i32
// CHECK:STDOUT:   %Opt.loc13_34.1 => constants.%Opt.90b
// CHECK:STDOUT:   %.loc13_34.2 => constants.%.26f
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.52f
// CHECK:STDOUT:   %return.param_patt.loc13_34.2 => constants.%return.param_patt.b9f
// CHECK:STDOUT:   %return.patt.loc13_26.2 => constants.%return.patt.d30
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.fa8
// CHECK:STDOUT:   %tuple.type => constants.%tuple.type.294
// CHECK:STDOUT:   %.loc13_51.4 => constants.%.ece
// CHECK:STDOUT:   %uninit => constants.%uninit.96b
// CHECK:STDOUT:   %Opt.val => constants.%Opt.val.306
// CHECK:STDOUT:   %Copy.lookup_impl_witness => constants.%custom_witness.bab
// CHECK:STDOUT:   %Copy.facet.loc13_51.3 => constants.%Copy.facet.329
// CHECK:STDOUT:   %Copy.WithSelf.Op.type => constants.%Copy.WithSelf.Op.type.84b
// CHECK:STDOUT:   %.loc13_51.5 => constants.%.9a2
// CHECK:STDOUT:   %impl.elem0.loc13_51.2 => constants.%Copy.WithSelf.Op.416
// CHECK:STDOUT:   %bound_method.loc13_51.3 => constants.%Copy.WithSelf.Op.bound
// CHECK:STDOUT:   %specific_impl_fn.loc13_51.2 => constants.%Copy.WithSelf.Op.416
// CHECK:STDOUT:   %bound_method.loc13_51.4 => constants.%Copy.WithSelf.Op.bound
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- shadowed_user_impl.carbon = $shadowed_user_impl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Flag: type = class_type @Flag [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %pattern_type.5bc: type = pattern_type %Flag [concrete]
// CHECK:STDOUT:   %.97d: Core.Form = init_form %Flag [concrete]
// CHECK:STDOUT:   %return.param_patt.f50: %pattern_type.5bc = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.aa2: %pattern_type.5bc = return_slot_pattern %return.param_patt.f50, %Flag [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7f5: type = fn_type @Copy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.416: %Copy.WithSelf.Op.type.7f5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.bab: <witness> = custom_witness (%Copy.WithSelf.Op.416), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.ef9: %Copy.type = facet_value %Flag, (%custom_witness.bab) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.55d: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.ef9) [concrete]
// CHECK:STDOUT:   %.114: type = fn_type_with_self_type %Copy.WithSelf.Op.type.55d, %Copy.facet.ef9 [concrete]
// CHECK:STDOUT:   %f.param_patt: %pattern_type.5bc = value_param_pattern [concrete]
// CHECK:STDOUT:   %f.patt: %pattern_type.5bc = wrapper_binding_pattern f, %f.param_patt [concrete]
// CHECK:STDOUT:   %CopyIt.type: type = fn_type @CopyIt [concrete]
// CHECK:STDOUT:   %CopyIt: %CopyIt.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %CopyIt.decl: %CopyIt.type = fn_decl @CopyIt [concrete = constants.%CopyIt] {
// CHECK:STDOUT:     %f.param_patt: %pattern_type.5bc = value_param_pattern [concrete = constants.%f.param_patt]
// CHECK:STDOUT:     %f.patt: %pattern_type.5bc = wrapper_binding_pattern f, %f.param_patt [concrete = constants.%f.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.5bc = out_param_pattern [concrete = constants.%return.param_patt.f50]
// CHECK:STDOUT:     %return.patt: %pattern_type.5bc = return_slot_pattern %return.param_patt, %Flag.ref.loc24_23 [concrete = constants.%return.patt.aa2]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %Flag.ref.loc24_23: type = name_ref Flag, file.%Flag.decl [concrete = constants.%Flag]
// CHECK:STDOUT:     %.loc24_23.2: Core.Form = init_form %Flag.ref.loc24_23 [concrete = constants.%.97d]
// CHECK:STDOUT:     %f.param: %Flag = value_param call_param0
// CHECK:STDOUT:     %Flag.ref.loc24_14: type = name_ref Flag, file.%Flag.decl [concrete = constants.%Flag]
// CHECK:STDOUT:     %f: %Flag = wrapper_binding f, %f.param
// CHECK:STDOUT:     %return.param: ref %Flag = out_param call_param1
// CHECK:STDOUT:     %return: ref %Flag = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @CopyIt(%f.param: %Flag) -> out %return.param: %Flag {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %f.ref: %Flag = name_ref f, %f
// CHECK:STDOUT:   %impl.elem0: %.114 = impl_witness_access constants.%custom_witness.bab, element0 [concrete = constants.%Copy.WithSelf.Op.416]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %f.ref, %impl.elem0
// CHECK:STDOUT:   %.loc24_23.1: ref %Flag = splice_block %return.param {}
// CHECK:STDOUT:   %Copy.WithSelf.Op.call: init %Flag to %.loc24_23.1 = call %bound_method(%f.ref)
// CHECK:STDOUT:   return %Copy.WithSelf.Op.call to %return.param
// CHECK:STDOUT: }
// CHECK:STDOUT:
