// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/as/maybe_unformed_value_repr.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/as/maybe_unformed_value_repr.carbon

// Fork (OP-2, fork/optional2/plan.md §4, W-171): removing `MaybeUnformed` from
// a value whose value representation differs from the result's goes through a
// reference (`value_as_ref`, then `acquire_value`); `MaybeUnformed(bool)` is
// passed by pointer and `bool` by copy. Where the two representations agree,
// or are unknown until a specific is lowered, the conversion is an
// `as_compatible` alone, and lowering converts the representation per specific
// (lower/testdata/builtins/maybe_unformed_value_repr.carbon).

// --- bool.carbon

library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn FromBool(m: Core.MaybeUnformed(bool)) -> bool { return m unsafe as bool; }
//@dump-sem-ir-end

// --- i32.carbon

library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn FromI32(m: Core.MaybeUnformed(i32)) -> i32 { return m unsafe as i32; }
//@dump-sem-ir-end

// --- generic.carbon

library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
fn Unwrap[T: Core.Copy & Core.Destroy](m: Core.MaybeUnformed(T)) -> T {
  return m unsafe as T;
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- bool.carbon = $bool.2
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %MaybeUnformed.type: type = parameterized_class_name_type @MaybeUnformed [concrete]
// CHECK:STDOUT:   %MaybeUnformed.generic: %MaybeUnformed.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %pattern_type.831: type = pattern_type bool [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.687: type = fn_type @SubobjectDestroy.WithSelf.Op.loc5 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f: %SubobjectDestroy.WithSelf.Op.type.687 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.b4b: %SubobjectDestroy.type = facet_value bool, (%custom_witness.b80) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.198: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.b4b) [concrete]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value bool, (%custom_witness.b80, %DestroyImpl.impl_witness.198) [concrete]
// CHECK:STDOUT:   %MaybeUnformed.f07: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet) [concrete]
// CHECK:STDOUT:   %pattern_type.65a: type = pattern_type %MaybeUnformed.f07 [concrete]
// CHECK:STDOUT:   %m.param_patt: %pattern_type.65a = value_param_pattern [concrete]
// CHECK:STDOUT:   %m.patt: %pattern_type.65a = wrapper_binding_pattern m, %m.param_patt [concrete]
// CHECK:STDOUT:   %.f34: Core.Form = init_form bool [concrete]
// CHECK:STDOUT:   %return.param_patt.5a1: %pattern_type.831 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.c0c: %pattern_type.831 = return_slot_pattern %return.param_patt.5a1, bool [concrete]
// CHECK:STDOUT:   %FromBool.type: type = fn_type @FromBool [concrete]
// CHECK:STDOUT:   %FromBool: %FromBool.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.9c1: <witness> = impl_witness imports.%Copy.impl_witness_table.296 [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value bool, (%Copy.impl_witness.9c1) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.93a: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.41c: type = fn_type_with_self_type %Copy.WithSelf.Op.type.93a, %Copy.facet [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.type: type = fn_type @bool.as.Copy.impl.Op [concrete]
// CHECK:STDOUT:   %bool.as.Copy.impl.Op: %bool.as.Copy.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .MaybeUnformed = %Core.MaybeUnformed
// CHECK:STDOUT:     .Bool = %Core.Bool
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.MaybeUnformed: %MaybeUnformed.type = import_ref Core//prelude/types/maybe_unformed, MaybeUnformed, loaded [concrete = constants.%MaybeUnformed.generic]
// CHECK:STDOUT:   %Core.Bool: type = import_ref Core//prelude/types/bool, Bool, loaded [concrete = bool]
// CHECK:STDOUT:   %Core.import_ref.480 = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.480), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.import_ref.9c3: %bool.as.Copy.impl.Op.type = import_ref Core//prelude/copy, loc{{\d+_\d+}}, loaded [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %Copy.impl_witness_table.296 = impl_witness_table (%Core.import_ref.9c3), @bool.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %FromBool.decl: %FromBool.type = fn_decl @FromBool [concrete = constants.%FromBool] {
// CHECK:STDOUT:     %m.param_patt: %pattern_type.65a = value_param_pattern [concrete = constants.%m.param_patt]
// CHECK:STDOUT:     %m.patt: %pattern_type.65a = wrapper_binding_pattern m, %m.param_patt [concrete = constants.%m.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.831 = out_param_pattern [concrete = constants.%return.param_patt.5a1]
// CHECK:STDOUT:     %return.patt: %pattern_type.831 = return_slot_pattern %return.param_patt, %.loc5_45.1 [concrete = constants.%return.patt.c0c]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %.loc5_45.1: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:     %.loc5_45.2: Core.Form = init_form %.loc5_45.1 [concrete = constants.%.f34]
// CHECK:STDOUT:     %m.param: %MaybeUnformed.f07 = value_param call_param0
// CHECK:STDOUT:     %.loc5_39.1: type = splice_block %MaybeUnformed [concrete = constants.%MaybeUnformed.f07] {
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %MaybeUnformed.ref: %MaybeUnformed.type = name_ref MaybeUnformed, imports.%Core.MaybeUnformed [concrete = constants.%MaybeUnformed.generic]
// CHECK:STDOUT:       %.loc5_35: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:       %Destroy.facet: %Destroy.type = facet_value %.loc5_35, (constants.%custom_witness.b80, constants.%DestroyImpl.impl_witness.198) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:       %.loc5_39.2: %Destroy.type = converted %.loc5_35, %Destroy.facet [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:       %MaybeUnformed: type = class_type @MaybeUnformed, @MaybeUnformed(constants.%Destroy.facet) [concrete = constants.%MaybeUnformed.f07]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %m: %MaybeUnformed.f07 = wrapper_binding m, %m.param
// CHECK:STDOUT:     %return.param: ref bool = out_param call_param1
// CHECK:STDOUT:     %return: ref bool = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5(%self.param: ref bool) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @FromBool(%m.param: %MaybeUnformed.f07) -> out %return.param: bool {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %m.ref: %MaybeUnformed.f07 = name_ref m, %m
// CHECK:STDOUT:   %.loc5_71: type = type_literal bool [concrete = bool]
// CHECK:STDOUT:   %.loc5_68.1: ref %MaybeUnformed.f07 = value_as_ref %m.ref
// CHECK:STDOUT:   %.loc5_68.2: ref bool = as_compatible %.loc5_68.1
// CHECK:STDOUT:   %.loc5_68.3: bool = acquire_value %.loc5_68.2
// CHECK:STDOUT:   %.loc5_68.4: bool = converted %m.ref, %.loc5_68.3
// CHECK:STDOUT:   %impl.elem0: %.41c = impl_witness_access constants.%Copy.impl_witness.9c1, element0 [concrete = constants.%bool.as.Copy.impl.Op]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %.loc5_68.4, %impl.elem0
// CHECK:STDOUT:   %bool.as.Copy.impl.Op.call: init bool = call %bound_method(%.loc5_68.4)
// CHECK:STDOUT:   return %bool.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- i32.carbon = $i32
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %MaybeUnformed.type: type = parameterized_class_name_type @MaybeUnformed [concrete]
// CHECK:STDOUT:   %MaybeUnformed.generic: %MaybeUnformed.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %DestroyImpl.type: type = facet_type <@DestroyImpl> [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %Int.type: type = parameterized_class_name_type @Int [concrete]
// CHECK:STDOUT:   %Int.generic: %Int.type = struct_value () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %T.c7a: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.37b: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.c7a) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.ccd: %T.as_type.as.DestroyImpl.impl.Op.type.37b = struct_value () [symbolic]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.6870fd.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc5_37.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.30f1ee.2: %SubobjectDestroy.WithSelf.Op.type.6870fd.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.b80ef6.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.30f1ee.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.825: %SubobjectDestroy.type = facet_value %i32, (%custom_witness.b80ef6.2) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.6dc: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.a29, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.825) [concrete]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %i32, (%custom_witness.b80ef6.2, %DestroyImpl.impl_witness.6dc) [concrete]
// CHECK:STDOUT:   %MaybeUnformed.c4e: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet) [concrete]
// CHECK:STDOUT:   %pattern_type.f3a: type = pattern_type %MaybeUnformed.c4e [concrete]
// CHECK:STDOUT:   %m.param_patt: %pattern_type.f3a = value_param_pattern [concrete]
// CHECK:STDOUT:   %m.patt: %pattern_type.f3a = wrapper_binding_pattern m, %m.param_patt [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %FromI32.type: type = fn_type @FromI32 [concrete]
// CHECK:STDOUT:   %FromI32: %FromI32.type = struct_value () [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.032: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.9dc: %Int.as.Copy.impl.Op.type.032 = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.a09: <witness> = impl_witness imports.%Copy.impl_witness_table.d7c, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %i32, (%Copy.impl_witness.a09) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.c66: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.0fb: type = fn_type_with_self_type %Copy.WithSelf.Op.type.c66, %Copy.facet [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.1ce: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.ec0: %Int.as.Copy.impl.Op.type.1ce = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.ec0, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .MaybeUnformed = %Core.MaybeUnformed
// CHECK:STDOUT:     .Int = %Core.Int
// CHECK:STDOUT:     .SubobjectDestroy = %Core.SubobjectDestroy
// CHECK:STDOUT:     .DestroyImpl = %Core.DestroyImpl
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.MaybeUnformed: %MaybeUnformed.type = import_ref Core//prelude/types/maybe_unformed, MaybeUnformed, loaded [concrete = constants.%MaybeUnformed.generic]
// CHECK:STDOUT:   %Core.Int: %Int.type = import_ref Core//prelude/types/int, Int, loaded [concrete = constants.%Int.generic]
// CHECK:STDOUT:   %Core.SubobjectDestroy: type = import_ref Core//prelude/destroy, SubobjectDestroy, loaded [concrete = constants.%SubobjectDestroy.type]
// CHECK:STDOUT:   %Core.DestroyImpl: type = import_ref Core//prelude/destroy, DestroyImpl, loaded [concrete = constants.%DestroyImpl.type]
// CHECK:STDOUT:   %Core.import_ref.d14: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.37b) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.ccd)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.a29 = impl_witness_table (%Core.import_ref.d14), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.import_ref.69b: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.032) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.9dc)]
// CHECK:STDOUT:   %Copy.impl_witness_table.d7c = impl_witness_table (%Core.import_ref.69b), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %FromI32.decl: %FromI32.type = fn_decl @FromI32 [concrete = constants.%FromI32] {
// CHECK:STDOUT:     %m.param_patt: %pattern_type.f3a = value_param_pattern [concrete = constants.%m.param_patt]
// CHECK:STDOUT:     %m.patt: %pattern_type.f3a = wrapper_binding_pattern m, %m.param_patt [concrete = constants.%m.patt]
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc5_43 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc5_43: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:     %.loc5_43: Core.Form = init_form %i32.loc5_43 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %m.param: %MaybeUnformed.c4e = value_param call_param0
// CHECK:STDOUT:     %.loc5_37.1: type = splice_block %MaybeUnformed [concrete = constants.%MaybeUnformed.c4e] {
// CHECK:STDOUT:       %Core.ref: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %MaybeUnformed.ref: %MaybeUnformed.type = name_ref MaybeUnformed, imports.%Core.MaybeUnformed [concrete = constants.%MaybeUnformed.generic]
// CHECK:STDOUT:       %i32.loc5_34: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:       %Destroy.facet: %Destroy.type = facet_value %i32.loc5_34, (constants.%custom_witness.b80ef6.2, constants.%DestroyImpl.impl_witness.6dc) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:       %.loc5_37.2: %Destroy.type = converted %i32.loc5_34, %Destroy.facet [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:       %MaybeUnformed: type = class_type @MaybeUnformed, @MaybeUnformed(constants.%Destroy.facet) [concrete = constants.%MaybeUnformed.c4e]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %m: %MaybeUnformed.c4e = wrapper_binding m, %m.param
// CHECK:STDOUT:     %return.param: ref %i32 = out_param call_param1
// CHECK:STDOUT:     %return: ref %i32 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_37.1(%self.param: ref %i32.builtin) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc5_37.2(%self.param: ref %i32) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @FromI32(%m.param: %MaybeUnformed.c4e) -> out %return.param: %i32 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %m.ref: %MaybeUnformed.c4e = name_ref m, %m
// CHECK:STDOUT:   %i32.loc5_68: type = type_literal constants.%i32 [concrete = constants.%i32]
// CHECK:STDOUT:   %.loc5_65.1: %i32 = as_compatible %m.ref
// CHECK:STDOUT:   %.loc5_65.2: %i32 = converted %m.ref, %.loc5_65.1
// CHECK:STDOUT:   %impl.elem0: %.0fb = impl_witness_access constants.%Copy.impl_witness.a09, element0 [concrete = constants.%Int.as.Copy.impl.Op.ec0]
// CHECK:STDOUT:   %bound_method.loc5_65.1: <bound method> = bound_method %.loc5_65.2, %impl.elem0
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Int.as.Copy.impl.Op(constants.%int_32) [concrete = constants.%Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:   %bound_method.loc5_65.2: <bound method> = bound_method %.loc5_65.2, %specific_fn
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.loc5_65.2(%.loc5_65.2)
// CHECK:STDOUT:   return %Int.as.Copy.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- generic.carbon = $generic
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %BitAndWith.type.a06: type = generic_interface_type @BitAndWith [concrete]
// CHECK:STDOUT:   %BitAndWith.generic: %BitAndWith.type.a06 = struct_value () [concrete]
// CHECK:STDOUT:   %BitAndWith.type.968: type = facet_type <@BitAndWith, @BitAndWith(type)> [concrete]
// CHECK:STDOUT:   %BitAndWith.impl_witness: <witness> = impl_witness imports.%BitAndWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %BitAndWith.facet: %BitAndWith.type.968 = facet_value type, (%BitAndWith.impl_witness) [concrete]
// CHECK:STDOUT:   %BitAndWith.WithSelf.Op.type.d49: type = fn_type @BitAndWith.WithSelf.Op, @BitAndWith.WithSelf(type, %BitAndWith.facet) [concrete]
// CHECK:STDOUT:   %.c76: type = fn_type_with_self_type %BitAndWith.WithSelf.Op.type.d49, %BitAndWith.facet [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.type: type = fn_type @type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op: %type.as.BitAndWith.impl.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %type.as.BitAndWith.impl.Op.bound: <bound method> = bound_method %Copy.type, %type.as.BitAndWith.impl.Op [concrete]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %pattern_type.fd4: type = pattern_type %facet_type.130 [concrete]
// CHECK:STDOUT:   %T.patt.d65: %pattern_type.fd4 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.ee8: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.type: type = parameterized_class_name_type @MaybeUnformed [concrete]
// CHECK:STDOUT:   %MaybeUnformed.generic: %MaybeUnformed.type = struct_value () [concrete]
// CHECK:STDOUT:   %T.as_type.e84: type = facet_access_type %T.ee8 [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.d74: <witness> = lookup_impl_witness %T.ee8, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %T.ee8, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %T.as_type.e84, (%DestroyImpl.lookup_impl_witness.d74, %SubobjectDestroy.lookup_impl_witness) [symbolic]
// CHECK:STDOUT:   %MaybeUnformed.d32: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet) [symbolic]
// CHECK:STDOUT:   %pattern_type.acf: type = pattern_type %MaybeUnformed.d32 [symbolic]
// CHECK:STDOUT:   %m.param_patt: %pattern_type.acf = value_param_pattern [symbolic]
// CHECK:STDOUT:   %m.patt: %pattern_type.acf = wrapper_binding_pattern m, %m.param_patt [symbolic]
// CHECK:STDOUT:   %.17e: Core.Form = init_form %T.as_type.e84 [symbolic]
// CHECK:STDOUT:   %pattern_type.bbf: type = pattern_type %T.as_type.e84 [symbolic]
// CHECK:STDOUT:   %return.param_patt.77d: %pattern_type.bbf = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.3ce: %pattern_type.bbf = return_slot_pattern %return.param_patt.77d, %T.as_type.e84 [symbolic]
// CHECK:STDOUT:   %Unwrap.type: type = fn_type @Unwrap [concrete]
// CHECK:STDOUT:   %Unwrap: %Unwrap.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.fa7: <witness> = require_complete_type %MaybeUnformed.d32 [symbolic]
// CHECK:STDOUT:   %require_complete.5d5: <witness> = require_complete_type %T.as_type.e84 [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.041: <witness> = lookup_impl_witness %T.ee8, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %T.as_type.e84, (%Copy.lookup_impl_witness.041) [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.3c8: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [symbolic]
// CHECK:STDOUT:   %.8f3: type = fn_type_with_self_type %Copy.WithSelf.Op.type.3c8, %Copy.facet [symbolic]
// CHECK:STDOUT:   %impl.elem0.186: %.8f3 = impl_witness_access %Copy.lookup_impl_witness.041, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.7dd: <specific function> = specific_impl_function %impl.elem0.186, @Copy.WithSelf.Op(%Copy.facet) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core: <namespace> = namespace file.%Core.import, [concrete] {
// CHECK:STDOUT:     .Copy = %Core.Copy
// CHECK:STDOUT:     .Destroy = %Core.Destroy
// CHECK:STDOUT:     .BitAndWith = %Core.BitAndWith
// CHECK:STDOUT:     .MaybeUnformed = %Core.MaybeUnformed
// CHECK:STDOUT:     import Core//prelude
// CHECK:STDOUT:     import Core//prelude/...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.Copy: type = import_ref Core//prelude/copy, Copy, loaded [concrete = constants.%Copy.type]
// CHECK:STDOUT:   %Core.Destroy: type = import_ref Core//prelude/destroy, Destroy, loaded [concrete = constants.%Destroy.type]
// CHECK:STDOUT:   %Core.BitAndWith: %BitAndWith.type.a06 = import_ref Core//prelude/operators/bitwise, BitAndWith, loaded [concrete = constants.%BitAndWith.generic]
// CHECK:STDOUT:   %Core.import_ref.992 = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.9c3: %type.as.BitAndWith.impl.Op.type = import_ref Core//prelude/operators/bitwise, loc{{\d+_\d+}}, loaded [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:   %BitAndWith.impl_witness_table = impl_witness_table (%Core.import_ref.992, %Core.import_ref.9c3), @type.as.BitAndWith.impl [concrete]
// CHECK:STDOUT:   %Core.MaybeUnformed: %MaybeUnformed.type = import_ref Core//prelude/types/maybe_unformed, MaybeUnformed, loaded [concrete = constants.%MaybeUnformed.generic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Unwrap.decl: %Unwrap.type = fn_decl @Unwrap [concrete = constants.%Unwrap] {
// CHECK:STDOUT:     %T.patt.loc5_12.1: %pattern_type.fd4 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc5_12.2 (constants.%T.patt.d65)]
// CHECK:STDOUT:     %m.param_patt.loc5_41.1: @Unwrap.%pattern_type.loc5_41 (%pattern_type.acf) = value_param_pattern [symbolic = %m.param_patt.loc5_41.2 (constants.%m.param_patt)]
// CHECK:STDOUT:     %m.patt.loc5_41.1: @Unwrap.%pattern_type.loc5_41 (%pattern_type.acf) = wrapper_binding_pattern m, %m.param_patt.loc5_41.1 [symbolic = %m.patt.loc5_41.2 (constants.%m.patt)]
// CHECK:STDOUT:     %return.param_patt.loc5_69.1: @Unwrap.%pattern_type.loc5_69 (%pattern_type.bbf) = out_param_pattern [symbolic = %return.param_patt.loc5_69.2 (constants.%return.param_patt.77d)]
// CHECK:STDOUT:     %return.patt.loc5_66.1: @Unwrap.%pattern_type.loc5_69 (%pattern_type.bbf) = return_slot_pattern %return.param_patt.loc5_69.1, %.loc5_69.3 [symbolic = %return.patt.loc5_66.2 (constants.%return.patt.3ce)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %T.ref.loc5_69: %facet_type.130 = name_ref T, %T.loc5_12.2 [symbolic = %T.loc5_12.1 (constants.%T.ee8)]
// CHECK:STDOUT:     %T.as_type.loc5_69: type = facet_access_type %T.ref.loc5_69 [symbolic = %T.as_type.loc5_63.1 (constants.%T.as_type.e84)]
// CHECK:STDOUT:     %.loc5_69.3: type = converted %T.ref.loc5_69, %T.as_type.loc5_69 [symbolic = %T.as_type.loc5_63.1 (constants.%T.as_type.e84)]
// CHECK:STDOUT:     %.loc5_69.4: Core.Form = init_form %.loc5_69.3 [symbolic = %.loc5_69.2 (constants.%.17e)]
// CHECK:STDOUT:     %.loc5_24.1: type = splice_block %.loc5_24.3 [concrete = constants.%facet_type.130] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %Core.ref.loc5_14: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Copy.ref: type = name_ref Copy, imports.%Core.Copy [concrete = constants.%Copy.type]
// CHECK:STDOUT:       %Core.ref.loc5_26: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %Destroy.ref: type = name_ref Destroy, imports.%Core.Destroy [concrete = constants.%Destroy.type]
// CHECK:STDOUT:       %impl.elem1: %.c76 = impl_witness_access constants.%BitAndWith.impl_witness, element1 [concrete = constants.%type.as.BitAndWith.impl.Op]
// CHECK:STDOUT:       %bound_method.loc5: <bound method> = bound_method %Copy.ref, %impl.elem1 [concrete = constants.%type.as.BitAndWith.impl.Op.bound]
// CHECK:STDOUT:       %type.as.BitAndWith.impl.Op.call: init type = call %bound_method.loc5(%Copy.ref, %Destroy.ref) [concrete = constants.%facet_type.130]
// CHECK:STDOUT:       %.loc5_24.2: type = value_of_initializer %type.as.BitAndWith.impl.Op.call [concrete = constants.%facet_type.130]
// CHECK:STDOUT:       %.loc5_24.3: type = converted %type.as.BitAndWith.impl.Op.call, %.loc5_24.2 [concrete = constants.%facet_type.130]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc5_12.2: %facet_type.130 = symbolic_binding T, 0 [symbolic = %T.loc5_12.1 (constants.%T.ee8)]
// CHECK:STDOUT:     %m.param: @Unwrap.%MaybeUnformed.loc5_63.1 (%MaybeUnformed.d32) = value_param call_param0
// CHECK:STDOUT:     %.loc5_63.1: type = splice_block %MaybeUnformed.loc5_63.2 [symbolic = %MaybeUnformed.loc5_63.1 (constants.%MaybeUnformed.d32)] {
// CHECK:STDOUT:       %Core.ref.loc5_43: <namespace> = name_ref Core, imports.%Core [concrete = imports.%Core]
// CHECK:STDOUT:       %MaybeUnformed.ref: %MaybeUnformed.type = name_ref MaybeUnformed, imports.%Core.MaybeUnformed [concrete = constants.%MaybeUnformed.generic]
// CHECK:STDOUT:       %T.ref.loc5_62: %facet_type.130 = name_ref T, %T.loc5_12.2 [symbolic = %T.loc5_12.1 (constants.%T.ee8)]
// CHECK:STDOUT:       %T.as_type.loc5_63.2: type = facet_access_type %T.ref.loc5_62 [symbolic = %T.as_type.loc5_63.1 (constants.%T.as_type.e84)]
// CHECK:STDOUT:       %Destroy.facet.loc5_63.2: %Destroy.type = facet_value %T.as_type.loc5_63.2, (constants.%DestroyImpl.lookup_impl_witness.d74, constants.%SubobjectDestroy.lookup_impl_witness) [symbolic = %Destroy.facet.loc5_63.1 (constants.%Destroy.facet)]
// CHECK:STDOUT:       %.loc5_63.2: %Destroy.type = converted %T.ref.loc5_62, %Destroy.facet.loc5_63.2 [symbolic = %Destroy.facet.loc5_63.1 (constants.%Destroy.facet)]
// CHECK:STDOUT:       %MaybeUnformed.loc5_63.2: type = class_type @MaybeUnformed, @MaybeUnformed(constants.%Destroy.facet) [symbolic = %MaybeUnformed.loc5_63.1 (constants.%MaybeUnformed.d32)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %m: @Unwrap.%MaybeUnformed.loc5_63.1 (%MaybeUnformed.d32) = wrapper_binding m, %m.param
// CHECK:STDOUT:     %return.param: ref @Unwrap.%T.as_type.loc5_63.1 (%T.as_type.e84) = out_param call_param1
// CHECK:STDOUT:     %return: ref @Unwrap.%T.as_type.loc5_63.1 (%T.as_type.e84) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @Unwrap(%T.loc5_12.2: %facet_type.130) {
// CHECK:STDOUT:   %T.patt.loc5_12.2: %pattern_type.fd4 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc5_12.2 (constants.%T.patt.d65)]
// CHECK:STDOUT:   %T.loc5_12.1: %facet_type.130 = symbolic_binding T, 0 [symbolic = %T.loc5_12.1 (constants.%T.ee8)]
// CHECK:STDOUT:   %T.as_type.loc5_63.1: type = facet_access_type %T.loc5_12.1 [symbolic = %T.as_type.loc5_63.1 (constants.%T.as_type.e84)]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc5_12.1, @DestroyImpl [symbolic = %DestroyImpl.lookup_impl_witness (constants.%DestroyImpl.lookup_impl_witness.d74)]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc5_12.1, @SubobjectDestroy [symbolic = %SubobjectDestroy.lookup_impl_witness (constants.%SubobjectDestroy.lookup_impl_witness)]
// CHECK:STDOUT:   %Destroy.facet.loc5_63.1: %Destroy.type = facet_value %T.as_type.loc5_63.1, (%DestroyImpl.lookup_impl_witness, %SubobjectDestroy.lookup_impl_witness) [symbolic = %Destroy.facet.loc5_63.1 (constants.%Destroy.facet)]
// CHECK:STDOUT:   %MaybeUnformed.loc5_63.1: type = class_type @MaybeUnformed, @MaybeUnformed(%Destroy.facet.loc5_63.1) [symbolic = %MaybeUnformed.loc5_63.1 (constants.%MaybeUnformed.d32)]
// CHECK:STDOUT:   %pattern_type.loc5_41: type = pattern_type %MaybeUnformed.loc5_63.1 [symbolic = %pattern_type.loc5_41 (constants.%pattern_type.acf)]
// CHECK:STDOUT:   %m.param_patt.loc5_41.2: @Unwrap.%pattern_type.loc5_41 (%pattern_type.acf) = value_param_pattern [symbolic = %m.param_patt.loc5_41.2 (constants.%m.param_patt)]
// CHECK:STDOUT:   %m.patt.loc5_41.2: @Unwrap.%pattern_type.loc5_41 (%pattern_type.acf) = wrapper_binding_pattern m, %m.param_patt.loc5_41.2 [symbolic = %m.patt.loc5_41.2 (constants.%m.patt)]
// CHECK:STDOUT:   %.loc5_69.2: Core.Form = init_form %T.as_type.loc5_63.1 [symbolic = %.loc5_69.2 (constants.%.17e)]
// CHECK:STDOUT:   %pattern_type.loc5_69: type = pattern_type %T.as_type.loc5_63.1 [symbolic = %pattern_type.loc5_69 (constants.%pattern_type.bbf)]
// CHECK:STDOUT:   %return.param_patt.loc5_69.2: @Unwrap.%pattern_type.loc5_69 (%pattern_type.bbf) = out_param_pattern [symbolic = %return.param_patt.loc5_69.2 (constants.%return.param_patt.77d)]
// CHECK:STDOUT:   %return.patt.loc5_66.2: @Unwrap.%pattern_type.loc5_69 (%pattern_type.bbf) = return_slot_pattern %return.param_patt.loc5_69.2, %T.as_type.loc5_63.1 [symbolic = %return.patt.loc5_66.2 (constants.%return.patt.3ce)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc5: <witness> = require_complete_type %MaybeUnformed.loc5_63.1 [symbolic = %require_complete.loc5 (constants.%require_complete.fa7)]
// CHECK:STDOUT:   %require_complete.loc6: <witness> = require_complete_type %T.as_type.loc5_63.1 [symbolic = %require_complete.loc6 (constants.%require_complete.5d5)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc5_12.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.041)]
// CHECK:STDOUT:   %Copy.facet.loc6_19.3: %Copy.type = facet_value %T.as_type.loc5_63.1, (%Copy.lookup_impl_witness) [symbolic = %Copy.facet.loc6_19.3 (constants.%Copy.facet)]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.loc6_19.3) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.3c8)]
// CHECK:STDOUT:   %.loc6_19.5: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %Copy.facet.loc6_19.3 [symbolic = %.loc6_19.5 (constants.%.8f3)]
// CHECK:STDOUT:   %impl.elem0.loc6_19.2: @Unwrap.%.loc6_19.5 (%.8f3) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc6_19.2 (constants.%impl.elem0.186)]
// CHECK:STDOUT:   %specific_impl_fn.loc6_19.2: <specific function> = specific_impl_function %impl.elem0.loc6_19.2, @Copy.WithSelf.Op(%Copy.facet.loc6_19.3) [symbolic = %specific_impl_fn.loc6_19.2 (constants.%specific_impl_fn.7dd)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%m.param: @Unwrap.%MaybeUnformed.loc5_63.1 (%MaybeUnformed.d32)) -> out %return.param: @Unwrap.%T.as_type.loc5_63.1 (%T.as_type.e84) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %m.ref: @Unwrap.%MaybeUnformed.loc5_63.1 (%MaybeUnformed.d32) = name_ref m, %m
// CHECK:STDOUT:     %T.ref.loc6: %facet_type.130 = name_ref T, %T.loc5_12.2 [symbolic = %T.loc5_12.1 (constants.%T.ee8)]
// CHECK:STDOUT:     %T.as_type.loc6: type = facet_access_type %T.ref.loc6 [symbolic = %T.as_type.loc5_63.1 (constants.%T.as_type.e84)]
// CHECK:STDOUT:     %.loc6_22: type = converted %T.ref.loc6, %T.as_type.loc6 [symbolic = %T.as_type.loc5_63.1 (constants.%T.as_type.e84)]
// CHECK:STDOUT:     %.loc6_19.1: @Unwrap.%T.as_type.loc5_63.1 (%T.as_type.e84) = as_compatible %m.ref
// CHECK:STDOUT:     %.loc6_19.2: @Unwrap.%T.as_type.loc5_63.1 (%T.as_type.e84) = converted %m.ref, %.loc6_19.1
// CHECK:STDOUT:     %impl.elem0.loc6_19.1: @Unwrap.%.loc6_19.5 (%.8f3) = impl_witness_access constants.%Copy.lookup_impl_witness.041, element0 [symbolic = %impl.elem0.loc6_19.2 (constants.%impl.elem0.186)]
// CHECK:STDOUT:     %bound_method.loc6_19.1: <bound method> = bound_method %.loc6_19.2, %impl.elem0.loc6_19.1
// CHECK:STDOUT:     %Copy.facet.loc6_19.1: %Copy.type = facet_value constants.%T.as_type.e84, (constants.%Copy.lookup_impl_witness.041) [symbolic = %Copy.facet.loc6_19.3 (constants.%Copy.facet)]
// CHECK:STDOUT:     %.loc6_19.3: %Copy.type = converted constants.%T.as_type.e84, %Copy.facet.loc6_19.1 [symbolic = %Copy.facet.loc6_19.3 (constants.%Copy.facet)]
// CHECK:STDOUT:     %Copy.facet.loc6_19.2: %Copy.type = facet_value constants.%T.as_type.e84, (constants.%Copy.lookup_impl_witness.041) [symbolic = %Copy.facet.loc6_19.3 (constants.%Copy.facet)]
// CHECK:STDOUT:     %.loc6_19.4: %Copy.type = converted constants.%T.as_type.e84, %Copy.facet.loc6_19.2 [symbolic = %Copy.facet.loc6_19.3 (constants.%Copy.facet)]
// CHECK:STDOUT:     %specific_impl_fn.loc6_19.1: <specific function> = specific_impl_function %impl.elem0.loc6_19.1, @Copy.WithSelf.Op(constants.%Copy.facet) [symbolic = %specific_impl_fn.loc6_19.2 (constants.%specific_impl_fn.7dd)]
// CHECK:STDOUT:     %bound_method.loc6_19.2: <bound method> = bound_method %.loc6_19.2, %specific_impl_fn.loc6_19.1
// CHECK:STDOUT:     %.loc5_69.1: ref @Unwrap.%T.as_type.loc5_63.1 (%T.as_type.e84) = splice_block %return.param {}
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @Unwrap.%T.as_type.loc5_63.1 (%T.as_type.e84) to %.loc5_69.1 = call %bound_method.loc6_19.2(%.loc6_19.2)
// CHECK:STDOUT:     return %Copy.WithSelf.Op.call to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @Unwrap(constants.%T.ee8) {
// CHECK:STDOUT:   %T.patt.loc5_12.2 => constants.%T.patt.d65
// CHECK:STDOUT:   %T.loc5_12.1 => constants.%T.ee8
// CHECK:STDOUT:   %T.as_type.loc5_63.1 => constants.%T.as_type.e84
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness => constants.%DestroyImpl.lookup_impl_witness.d74
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness => constants.%SubobjectDestroy.lookup_impl_witness
// CHECK:STDOUT:   %Destroy.facet.loc5_63.1 => constants.%Destroy.facet
// CHECK:STDOUT:   %MaybeUnformed.loc5_63.1 => constants.%MaybeUnformed.d32
// CHECK:STDOUT:   %pattern_type.loc5_41 => constants.%pattern_type.acf
// CHECK:STDOUT:   %m.param_patt.loc5_41.2 => constants.%m.param_patt
// CHECK:STDOUT:   %m.patt.loc5_41.2 => constants.%m.patt
// CHECK:STDOUT:   %.loc5_69.2 => constants.%.17e
// CHECK:STDOUT:   %pattern_type.loc5_69 => constants.%pattern_type.bbf
// CHECK:STDOUT:   %return.param_patt.loc5_69.2 => constants.%return.param_patt.77d
// CHECK:STDOUT:   %return.patt.loc5_66.2 => constants.%return.patt.3ce
// CHECK:STDOUT: }
// CHECK:STDOUT:
