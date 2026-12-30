// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// TODO: Add ranges and switch to "--dump-sem-ir-ranges=only".
// EXTRA-ARGS: --dump-sem-ir-ranges=if-present
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/convert.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/facet/convert_facet_value_value_to_blanket_impl.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/facet/convert_facet_value_value_to_blanket_impl.carbon

interface Eats {}
interface Animal {}

impl forall [A: Animal] A as Eats {}

fn Feed[T: Eats](unused e: T) {}

fn HandleAnimal[T: Animal](a: T) { Feed(a); }

// CHECK:STDOUT: --- convert_facet_value_value_to_blanket_impl.carbon = $convert_facet_value_value_to_blanket_impl
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Eats.type: type = facet_type <@Eats> [concrete]
// CHECK:STDOUT:   %Self.f6f: %Eats.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %Animal.type: type = facet_type <@Animal> [concrete]
// CHECK:STDOUT:   %Self.d8b: %Animal.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.fb2: type = pattern_type %Animal.type [concrete]
// CHECK:STDOUT:   %A.patt: %pattern_type.fb2 = symbolic_binding_pattern A, 0 [symbolic]
// CHECK:STDOUT:   %A: %Animal.type = symbolic_binding A, 0 [symbolic]
// CHECK:STDOUT:   %A.as_type: type = facet_access_type %A [symbolic]
// CHECK:STDOUT:   %.c564b4.1: <witness> = impl_self_witness %A, @Eats [symbolic]
// CHECK:STDOUT:   %Eats.impl_witness.24b143.1: <witness> = impl_witness @A.as_type.as.Eats.impl.%Eats.impl_witness_table, @A.as_type.as.Eats.impl(%A) [symbolic]
// CHECK:STDOUT:   %Eats.facet.27d: %Eats.type = facet_value %A.as_type, (%Eats.impl_witness.24b143.1) [symbolic]
// CHECK:STDOUT:   %pattern_type.39e: type = pattern_type %Eats.type [concrete]
// CHECK:STDOUT:   %T.patt.d75: %pattern_type.39e = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.f6f: %Eats.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.16a: type = facet_access_type %T.f6f [symbolic]
// CHECK:STDOUT:   %pattern_type.a58: type = pattern_type %T.as_type.16a [symbolic]
// CHECK:STDOUT:   %e.param_patt.733: %pattern_type.a58 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %e.patt.293: %pattern_type.a58 = wrapper_binding_pattern e, %e.param_patt.733 [symbolic]
// CHECK:STDOUT:   %Feed.type: type = fn_type @Feed [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %Feed: %Feed.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.1df: <witness> = require_complete_type %T.as_type.16a [symbolic]
// CHECK:STDOUT:   %T.patt.28d: %pattern_type.fb2 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.d8b: %Animal.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.35b: type = facet_access_type %T.d8b [symbolic]
// CHECK:STDOUT:   %pattern_type.34f: type = pattern_type %T.as_type.35b [symbolic]
// CHECK:STDOUT:   %a.param_patt: %pattern_type.34f = value_param_pattern [symbolic]
// CHECK:STDOUT:   %a.patt: %pattern_type.34f = wrapper_binding_pattern a, %a.param_patt [symbolic]
// CHECK:STDOUT:   %HandleAnimal.type: type = fn_type @HandleAnimal [concrete]
// CHECK:STDOUT:   %HandleAnimal: %HandleAnimal.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.b74: <witness> = require_complete_type %T.as_type.35b [symbolic]
// CHECK:STDOUT:   %Eats.lookup_impl_witness: <witness> = lookup_impl_witness %T.d8b, @Eats [symbolic]
// CHECK:STDOUT:   %.c564b4.2: <witness> = impl_self_witness %T.d8b, @Eats [symbolic]
// CHECK:STDOUT:   %Eats.impl_witness.24b143.2: <witness> = impl_witness @A.as_type.as.Eats.impl.%Eats.impl_witness_table, @A.as_type.as.Eats.impl(%T.d8b) [symbolic]
// CHECK:STDOUT:   %Eats.facet.6e5: %Eats.type = facet_value %T.as_type.35b, (%Eats.lookup_impl_witness) [symbolic]
// CHECK:STDOUT:   %e.param_patt.c62: %pattern_type.34f = value_param_pattern [symbolic]
// CHECK:STDOUT:   %e.patt.6ea: %pattern_type.34f = wrapper_binding_pattern e, %e.param_patt.c62 [symbolic]
// CHECK:STDOUT:   %Feed.specific_fn: <specific function> = specific_function %Feed, @Feed(%Eats.facet.6e5) [symbolic]
// CHECK:STDOUT:   %TrivialDestroyImpl.type: type = facet_type <@TrivialDestroyImpl> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .TrivialDestroyImpl = %Core.TrivialDestroyImpl
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.TrivialDestroyImpl: type = import_ref Core//prelude/parts/destroy, TrivialDestroyImpl, loaded [concrete = constants.%TrivialDestroyImpl.type]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/parts/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/parts/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   package: <namespace> = namespace [concrete] {
// CHECK:STDOUT:     .Core = imports.%Core
// CHECK:STDOUT:     .Eats = %Eats.decl
// CHECK:STDOUT:     .Animal = %Animal.decl
// CHECK:STDOUT:     .Feed = %Feed.decl
// CHECK:STDOUT:     .HandleAnimal = %HandleAnimal.decl
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import = import Core
// CHECK:STDOUT:   %Eats.decl: type = interface_decl @Eats [concrete = constants.%Eats.type] {} {}
// CHECK:STDOUT:   %Animal.decl: type = interface_decl @Animal [concrete = constants.%Animal.type] {} {}
// CHECK:STDOUT:   impl_decl @A.as_type.as.Eats.impl [concrete] {
// CHECK:STDOUT:     %A.patt.loc18_15.1: %pattern_type.fb2 = symbolic_binding_pattern A, 0 [symbolic = %A.patt.loc18_15.2 (constants.%A.patt)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %A.ref: %Animal.type = name_ref A, %A.loc18_15.1 [symbolic = %A.loc18_15.2 (constants.%A)]
// CHECK:STDOUT:     %A.as_type.loc18_25.1: type = facet_access_type %A.ref [symbolic = %A.as_type.loc18_25.2 (constants.%A.as_type)]
// CHECK:STDOUT:     %.loc18_25: type = converted %A.ref, %A.as_type.loc18_25.1 [symbolic = %A.as_type.loc18_25.2 (constants.%A.as_type)]
// CHECK:STDOUT:     %Eats.ref: type = name_ref Eats, file.%Eats.decl [concrete = constants.%Eats.type]
// CHECK:STDOUT:     %.loc18_17: type = splice_block %Animal.ref [concrete = constants.%Animal.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Animal.ref: type = name_ref Animal, file.%Animal.decl [concrete = constants.%Animal.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %A.loc18_15.1: %Animal.type = symbolic_binding A, 0 [symbolic = %A.loc18_15.2 (constants.%A)]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %.loc18: <witness> = impl_self_witness @A.as_type.as.Eats.impl.%.loc18_25, @Eats [symbolic = @A.as_type.as.Eats.impl.%.loc18_35 (constants.%.c564b4.1)]
// CHECK:STDOUT:   %Feed.decl: %Feed.type = fn_decl @Feed [concrete = constants.%Feed] {
// CHECK:STDOUT:     %T.patt.loc20_10.1: %pattern_type.39e = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc20_10.2 (constants.%T.patt.d75)]
// CHECK:STDOUT:     %e.param_patt.loc20_26.1: @Feed.%pattern_type (%pattern_type.a58) = value_param_pattern [symbolic = %e.param_patt.loc20_26.2 (constants.%e.param_patt.733)]
// CHECK:STDOUT:     %e.patt.loc20_26.1: @Feed.%pattern_type (%pattern_type.a58) = wrapper_binding_pattern e, %e.param_patt.loc20_26.1 [symbolic = %e.patt.loc20_26.2 (constants.%e.patt.293)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc20_12: type = splice_block %Eats.ref [concrete = constants.%Eats.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Eats.ref: type = name_ref Eats, file.%Eats.decl [concrete = constants.%Eats.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc20_10.2: %Eats.type = symbolic_binding T, 0 [symbolic = %T.loc20_10.1 (constants.%T.f6f)]
// CHECK:STDOUT:     %e.param: @Feed.%T.as_type.loc20_28.1 (%T.as_type.16a) = value_param call_param0
// CHECK:STDOUT:     %.loc20_28.1: type = splice_block %.loc20_28.2 [symbolic = %T.as_type.loc20_28.1 (constants.%T.as_type.16a)] {
// CHECK:STDOUT:       %T.ref: %Eats.type = name_ref T, %T.loc20_10.2 [symbolic = %T.loc20_10.1 (constants.%T.f6f)]
// CHECK:STDOUT:       %T.as_type.loc20_28.2: type = facet_access_type %T.ref [symbolic = %T.as_type.loc20_28.1 (constants.%T.as_type.16a)]
// CHECK:STDOUT:       %.loc20_28.2: type = converted %T.ref, %T.as_type.loc20_28.2 [symbolic = %T.as_type.loc20_28.1 (constants.%T.as_type.16a)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %e: @Feed.%T.as_type.loc20_28.1 (%T.as_type.16a) = wrapper_binding e, %e.param
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %HandleAnimal.decl: %HandleAnimal.type = fn_decl @HandleAnimal [concrete = constants.%HandleAnimal] {
// CHECK:STDOUT:     %T.patt.loc22_18.1: %pattern_type.fb2 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc22_18.2 (constants.%T.patt.28d)]
// CHECK:STDOUT:     %a.param_patt.loc22_29.1: @HandleAnimal.%pattern_type (%pattern_type.34f) = value_param_pattern [symbolic = %a.param_patt.loc22_29.2 (constants.%a.param_patt)]
// CHECK:STDOUT:     %a.patt.loc22_29.1: @HandleAnimal.%pattern_type (%pattern_type.34f) = wrapper_binding_pattern a, %a.param_patt.loc22_29.1 [symbolic = %a.patt.loc22_29.2 (constants.%a.patt)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc22_20: type = splice_block %Animal.ref [concrete = constants.%Animal.type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Animal.ref: type = name_ref Animal, file.%Animal.decl [concrete = constants.%Animal.type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc22_18.2: %Animal.type = symbolic_binding T, 0 [symbolic = %T.loc22_18.1 (constants.%T.d8b)]
// CHECK:STDOUT:     %a.param: @HandleAnimal.%T.as_type.loc22_31.1 (%T.as_type.35b) = value_param call_param0
// CHECK:STDOUT:     %.loc22_31.1: type = splice_block %.loc22_31.2 [symbolic = %T.as_type.loc22_31.1 (constants.%T.as_type.35b)] {
// CHECK:STDOUT:       %T.ref: %Animal.type = name_ref T, %T.loc22_18.2 [symbolic = %T.loc22_18.1 (constants.%T.d8b)]
// CHECK:STDOUT:       %T.as_type.loc22_31.2: type = facet_access_type %T.ref [symbolic = %T.as_type.loc22_31.1 (constants.%T.as_type.35b)]
// CHECK:STDOUT:       %.loc22_31.2: type = converted %T.ref, %T.as_type.loc22_31.2 [symbolic = %T.as_type.loc22_31.1 (constants.%T.as_type.35b)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %a: @HandleAnimal.%T.as_type.loc22_31.1 (%T.as_type.35b) = wrapper_binding a, %a.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: interface @Eats {
// CHECK:STDOUT:   %Self: %Eats.type = symbolic_binding Self, 0 [symbolic = constants.%Self.f6f]
// CHECK:STDOUT:   %Eats.WithSelf.decl = interface_with_self_decl @Eats [concrete]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = %Self
// CHECK:STDOUT:   witness = ()
// CHECK:STDOUT:
// CHECK:STDOUT: !requires:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: interface @Animal {
// CHECK:STDOUT:   %Self: %Animal.type = symbolic_binding Self, 0 [symbolic = constants.%Self.d8b]
// CHECK:STDOUT:   %Animal.WithSelf.decl = interface_with_self_decl @Animal [concrete]
// CHECK:STDOUT:
// CHECK:STDOUT: !members:
// CHECK:STDOUT:   .Self = %Self
// CHECK:STDOUT:   witness = ()
// CHECK:STDOUT:
// CHECK:STDOUT: !requires:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic impl @A.as_type.as.Eats.impl(%A.loc18_15.1: %Animal.type) {
// CHECK:STDOUT:   %A.patt.loc18_15.2: %pattern_type.fb2 = symbolic_binding_pattern A, 0 [symbolic = %A.patt.loc18_15.2 (constants.%A.patt)]
// CHECK:STDOUT:   %A.loc18_15.2: %Animal.type = symbolic_binding A, 0 [symbolic = %A.loc18_15.2 (constants.%A)]
// CHECK:STDOUT:   %A.as_type.loc18_25.2: type = facet_access_type %A.loc18_15.2 [symbolic = %A.as_type.loc18_25.2 (constants.%A.as_type)]
// CHECK:STDOUT:   %.loc18_35: <witness> = impl_self_witness %A.loc18_15.2, @Eats [symbolic = %.loc18_35 (constants.%.c564b4.1)]
// CHECK:STDOUT:   %Eats.impl_witness.loc18_35.2: <witness> = impl_witness %Eats.impl_witness_table, @A.as_type.as.Eats.impl(%A.loc18_15.2) [symbolic = %Eats.impl_witness.loc18_35.2 (constants.%Eats.impl_witness.24b143.1)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:
// CHECK:STDOUT:   impl: %.loc18_25 as %Eats.ref {
// CHECK:STDOUT:     %Eats.impl_witness_table = impl_witness_table (), @A.as_type.as.Eats.impl [concrete]
// CHECK:STDOUT:     %Eats.impl_witness.loc18_35.1: <witness> = impl_witness %Eats.impl_witness_table, @A.as_type.as.Eats.impl(constants.%A) [symbolic = %Eats.impl_witness.loc18_35.2 (constants.%Eats.impl_witness.24b143.1)]
// CHECK:STDOUT:
// CHECK:STDOUT:   !members:
// CHECK:STDOUT:     extend %Eats.ref
// CHECK:STDOUT:     witness = %Eats.impl_witness.loc18_35.1
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Feed(%T.loc20_10.2: %Eats.type) {
// CHECK:STDOUT:   %T.patt.loc20_10.2: %pattern_type.39e = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc20_10.2 (constants.%T.patt.d75)]
// CHECK:STDOUT:   %T.loc20_10.1: %Eats.type = symbolic_binding T, 0 [symbolic = %T.loc20_10.1 (constants.%T.f6f)]
// CHECK:STDOUT:   %T.as_type.loc20_28.1: type = facet_access_type %T.loc20_10.1 [symbolic = %T.as_type.loc20_28.1 (constants.%T.as_type.16a)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.as_type.loc20_28.1 [symbolic = %pattern_type (constants.%pattern_type.a58)]
// CHECK:STDOUT:   %e.param_patt.loc20_26.2: @Feed.%pattern_type (%pattern_type.a58) = value_param_pattern [symbolic = %e.param_patt.loc20_26.2 (constants.%e.param_patt.733)]
// CHECK:STDOUT:   %e.patt.loc20_26.2: @Feed.%pattern_type (%pattern_type.a58) = wrapper_binding_pattern e, %e.param_patt.loc20_26.2 [symbolic = %e.patt.loc20_26.2 (constants.%e.patt.293)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %T.as_type.loc20_28.1 [symbolic = %require_complete (constants.%require_complete.1df)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%e.param: @Feed.%T.as_type.loc20_28.1 (%T.as_type.16a)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @HandleAnimal(%T.loc22_18.2: %Animal.type) {
// CHECK:STDOUT:   %T.patt.loc22_18.2: %pattern_type.fb2 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc22_18.2 (constants.%T.patt.28d)]
// CHECK:STDOUT:   %T.loc22_18.1: %Animal.type = symbolic_binding T, 0 [symbolic = %T.loc22_18.1 (constants.%T.d8b)]
// CHECK:STDOUT:   %T.as_type.loc22_31.1: type = facet_access_type %T.loc22_18.1 [symbolic = %T.as_type.loc22_31.1 (constants.%T.as_type.35b)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.as_type.loc22_31.1 [symbolic = %pattern_type (constants.%pattern_type.34f)]
// CHECK:STDOUT:   %a.param_patt.loc22_29.2: @HandleAnimal.%pattern_type (%pattern_type.34f) = value_param_pattern [symbolic = %a.param_patt.loc22_29.2 (constants.%a.param_patt)]
// CHECK:STDOUT:   %a.patt.loc22_29.2: @HandleAnimal.%pattern_type (%pattern_type.34f) = wrapper_binding_pattern a, %a.param_patt.loc22_29.2 [symbolic = %a.patt.loc22_29.2 (constants.%a.patt)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %T.as_type.loc22_31.1 [symbolic = %require_complete (constants.%require_complete.b74)]
// CHECK:STDOUT:   %Eats.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc22_18.1, @Eats [symbolic = %Eats.lookup_impl_witness (constants.%Eats.lookup_impl_witness)]
// CHECK:STDOUT:   %Eats.facet.loc22_42.3: %Eats.type = facet_value %T.as_type.loc22_31.1, (%Eats.lookup_impl_witness) [symbolic = %Eats.facet.loc22_42.3 (constants.%Eats.facet.6e5)]
// CHECK:STDOUT:   %Feed.specific_fn.loc22_36.2: <specific function> = specific_function constants.%Feed, @Feed(%Eats.facet.loc22_42.3) [symbolic = %Feed.specific_fn.loc22_36.2 (constants.%Feed.specific_fn)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%a.param: @HandleAnimal.%T.as_type.loc22_31.1 (%T.as_type.35b)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %Feed.ref: %Feed.type = name_ref Feed, file.%Feed.decl [concrete = constants.%Feed]
// CHECK:STDOUT:     %a.ref: @HandleAnimal.%T.as_type.loc22_31.1 (%T.as_type.35b) = name_ref a, %a
// CHECK:STDOUT:     %Eats.facet.loc22_42.1: %Eats.type = facet_value constants.%T.as_type.35b, (constants.%Eats.lookup_impl_witness) [symbolic = %Eats.facet.loc22_42.3 (constants.%Eats.facet.6e5)]
// CHECK:STDOUT:     %.loc22_42.1: %Eats.type = converted constants.%T.as_type.35b, %Eats.facet.loc22_42.1 [symbolic = %Eats.facet.loc22_42.3 (constants.%Eats.facet.6e5)]
// CHECK:STDOUT:     %Eats.facet.loc22_42.2: %Eats.type = facet_value constants.%T.as_type.35b, (constants.%Eats.lookup_impl_witness) [symbolic = %Eats.facet.loc22_42.3 (constants.%Eats.facet.6e5)]
// CHECK:STDOUT:     %.loc22_42.2: %Eats.type = converted constants.%T.as_type.35b, %Eats.facet.loc22_42.2 [symbolic = %Eats.facet.loc22_42.3 (constants.%Eats.facet.6e5)]
// CHECK:STDOUT:     %Feed.specific_fn.loc22_36.1: <specific function> = specific_function %Feed.ref, @Feed(constants.%Eats.facet.6e5) [symbolic = %Feed.specific_fn.loc22_36.2 (constants.%Feed.specific_fn)]
// CHECK:STDOUT:     %Feed.call: init %empty_tuple.type = call %Feed.specific_fn.loc22_36.1(%a.ref)
// CHECK:STDOUT:     return
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc22(%self.param: ref %empty_tuple.type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Eats.WithSelf(constants.%Self.f6f) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Animal.WithSelf(constants.%Self.d8b) {}
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.as_type.as.Eats.impl(constants.%A) {
// CHECK:STDOUT:   %A.patt.loc18_15.2 => constants.%A.patt
// CHECK:STDOUT:   %A.loc18_15.2 => constants.%A
// CHECK:STDOUT:   %A.as_type.loc18_25.2 => constants.%A.as_type
// CHECK:STDOUT:   %.loc18_35 => constants.%.c564b4.1
// CHECK:STDOUT:   %Eats.impl_witness.loc18_35.2 => constants.%Eats.impl_witness.24b143.1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Eats.WithSelf(constants.%Eats.facet.27d) {
// CHECK:STDOUT: !definition:
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Feed(constants.%T.f6f) {
// CHECK:STDOUT:   %T.patt.loc20_10.2 => constants.%T.patt.d75
// CHECK:STDOUT:   %T.loc20_10.1 => constants.%T.f6f
// CHECK:STDOUT:   %T.as_type.loc20_28.1 => constants.%T.as_type.16a
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.a58
// CHECK:STDOUT:   %e.param_patt.loc20_26.2 => constants.%e.param_patt.733
// CHECK:STDOUT:   %e.patt.loc20_26.2 => constants.%e.patt.293
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @HandleAnimal(constants.%T.d8b) {
// CHECK:STDOUT:   %T.patt.loc22_18.2 => constants.%T.patt.28d
// CHECK:STDOUT:   %T.loc22_18.1 => constants.%T.d8b
// CHECK:STDOUT:   %T.as_type.loc22_31.1 => constants.%T.as_type.35b
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.34f
// CHECK:STDOUT:   %a.param_patt.loc22_29.2 => constants.%a.param_patt
// CHECK:STDOUT:   %a.patt.loc22_29.2 => constants.%a.patt
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @A.as_type.as.Eats.impl(constants.%T.d8b) {
// CHECK:STDOUT:   %A.patt.loc18_15.2 => constants.%A.patt
// CHECK:STDOUT:   %A.loc18_15.2 => constants.%T.d8b
// CHECK:STDOUT:   %A.as_type.loc18_25.2 => constants.%T.as_type.35b
// CHECK:STDOUT:   %.loc18_35 => constants.%.c564b4.2
// CHECK:STDOUT:   %Eats.impl_witness.loc18_35.2 => constants.%Eats.impl_witness.24b143.2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Feed(constants.%Eats.facet.6e5) {
// CHECK:STDOUT:   %T.patt.loc20_10.2 => constants.%T.patt.d75
// CHECK:STDOUT:   %T.loc20_10.1 => constants.%Eats.facet.6e5
// CHECK:STDOUT:   %T.as_type.loc20_28.1 => constants.%T.as_type.35b
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.34f
// CHECK:STDOUT:   %e.param_patt.loc20_26.2 => constants.%e.param_patt.c62
// CHECK:STDOUT:   %e.patt.loc20_26.2 => constants.%e.patt.6ea
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%require_complete.b74
// CHECK:STDOUT: }
// CHECK:STDOUT:
