// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/choice/imported_choice_branch.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/choice/imported_choice_branch.carbon

// --- storage.carbon
library "storage";

choice Slot(T: Core.Copy & Core.Destroy) { Empty, Full(item: T) }

interface Stored {
  let Type: Core.Destroy;
  fn Store(self) -> Type;
}

impl forall [T: Core.Copy & Core.Destroy] T as Stored
    where .Type = Slot(T) {
  fn Store(self) -> Slot(T) { return Slot(T).Full(self); }
}

class Envelope(T: Stored) {
  adapt T.Type;
  fn Make(x: T) -> Self { return x.Store() as Self; }
}

// --- user.carbon
library "[[@TEST_NAME]]";

import library "storage";

class Tracked {
  impl as Core.Copy { fn Op(unused self) -> Self { return {}; } }
  impl as Core.DestroyImpl { fn Op(unused ref self) {} }
}

// Naming the generated destruction branches cannot assume that the witness
// was instantiated at a parse node in this file.
//@dump-sem-ir-begin
fn Hold(t: Tracked) {
  var unused owner: Envelope(Tracked) = Envelope(Tracked).Make(t);
}
//@dump-sem-ir-end

// CHECK:STDOUT: --- user.carbon = $user
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Tracked: type = class_type @Tracked [concrete]
// CHECK:STDOUT:   %Copy.impl_witness.cea: <witness> = impl_witness @Tracked.as.Copy.impl.%Copy.impl_witness_table [concrete]
// CHECK:STDOUT:   %pattern_type.47e: type = pattern_type %Tracked [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.d79: <witness> = impl_witness @Tracked.as.DestroyImpl.impl.%DestroyImpl.impl_witness_table [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %t.param_patt.d03: %pattern_type.47e = value_param_pattern [concrete]
// CHECK:STDOUT:   %t.patt.360: %pattern_type.47e = wrapper_binding_pattern t, %t.param_patt.d03 [concrete]
// CHECK:STDOUT:   %Hold.type: type = fn_type @Hold [concrete]
// CHECK:STDOUT:   %Hold: %Hold.type = struct_value () [concrete]
// CHECK:STDOUT:   %Envelope.type: type = parameterized_class_name_type @Envelope [concrete]
// CHECK:STDOUT:   %Envelope.generic: %Envelope.type = struct_value () [concrete]
// CHECK:STDOUT:   %Stored.type: type = facet_type <@Stored> [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.291: %Stored.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %Envelope.Make.type.406: type = fn_type @Envelope.Make, @Envelope(%T.291) [symbolic]
// CHECK:STDOUT:   %Envelope.Make.94e: %Envelope.Make.type.406 = struct_value () [symbolic]
// CHECK:STDOUT:   %facet_type.130: type = facet_type <@Copy & @Destroy> [concrete]
// CHECK:STDOUT:   %T.745: %facet_type.130 = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Stored.impl.Store.type.eb3: type = fn_type @T.as_type.as.Stored.impl.Store, @T.as_type.as.Stored.impl(%T.745) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.Stored.impl.Store.31f: %T.as_type.as.Stored.impl.Store.type.eb3 = struct_value () [symbolic]
// CHECK:STDOUT:   %Slot.376: type = class_type @Slot, @Slot(%T.745) [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.lookup_impl_witness.7c1: <witness> = lookup_impl_witness %Slot.376, @SubobjectDestroy [symbolic]
// CHECK:STDOUT:   %DestroyImpl.lookup_impl_witness.39c: <witness> = lookup_impl_witness %Slot.376, @DestroyImpl [symbolic]
// CHECK:STDOUT:   %Destroy.facet.ed5: %Destroy.type = facet_value %Slot.376, (%DestroyImpl.lookup_impl_witness.39c, %SubobjectDestroy.lookup_impl_witness.7c1) [symbolic]
// CHECK:STDOUT:   %T.5b7: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.a6e: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.5b7) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.dfb: %T.as_type.as.DestroyImpl.impl.Op.type.a6e = struct_value () [symbolic]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.2: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_37.2 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.2: %SubobjectDestroy.WithSelf.Op.type.2cb159.2 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.2: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.2), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %facet_value: %facet_type.130 = facet_value %Tracked, (%Copy.impl_witness.cea, %DestroyImpl.impl_witness.d79, %custom_witness.d60edf.2) [concrete]
// CHECK:STDOUT:   %Slot.1b6: type = class_type @Slot, @Slot(%facet_value) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.8: type = fn_type @SubobjectDestroy.WithSelf.Op.7 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.8: %SubobjectDestroy.WithSelf.Op.type.2cb159.8 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.8: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.8), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.52e: %SubobjectDestroy.type = facet_value %Slot.1b6, (%custom_witness.d60edf.8) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.ab1: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.52e) [concrete]
// CHECK:STDOUT:   %Destroy.facet.b1f: %Destroy.type = facet_value %Slot.1b6, (%DestroyImpl.impl_witness.ab1, %custom_witness.d60edf.8) [concrete]
// CHECK:STDOUT:   %Stored.impl_witness.198: <witness> = impl_witness imports.%Stored.impl_witness_table, @T.as_type.as.Stored.impl(%facet_value) [concrete]
// CHECK:STDOUT:   %Stored.facet: %Stored.type = facet_value %Tracked, (%Stored.impl_witness.198) [concrete]
// CHECK:STDOUT:   %Envelope.700: type = class_type @Envelope, @Envelope(%Stored.facet) [concrete]
// CHECK:STDOUT:   %Envelope.Make.type.121: type = fn_type @Envelope.Make, @Envelope(%Stored.facet) [concrete]
// CHECK:STDOUT:   %Envelope.Make.f7e: %Envelope.Make.type.121 = struct_value () [concrete]
// CHECK:STDOUT:   %pattern_type.de0: type = pattern_type %Envelope.700 [concrete]
// CHECK:STDOUT:   %owner.patt: %pattern_type.de0 = ref_binding_pattern owner [concrete]
// CHECK:STDOUT:   %owner.var_patt: %pattern_type.de0 = var_pattern %owner.patt [concrete]
// CHECK:STDOUT:   %Envelope.Make.specific_fn: <specific function> = specific_function %Envelope.Make.f7e, @Envelope.Make(%Stored.facet) [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.type.2cb159.9: type = fn_type @SubobjectDestroy.WithSelf.Op.loc14_3 [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.WithSelf.Op.8f27e7.9: %SubobjectDestroy.WithSelf.Op.type.2cb159.9 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d60edf.9: <witness> = custom_witness (%SubobjectDestroy.WithSelf.Op.8f27e7.9), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.393: %SubobjectDestroy.type = facet_value %Envelope.700, (%custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.48b: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table.e5f, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.393) [concrete]
// CHECK:STDOUT:   %Destroy.facet.750: %Destroy.type = facet_value %Envelope.700, (%DestroyImpl.impl_witness.48b, %custom_witness.d60edf.9) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Main.Envelope: %Envelope.type = import_ref Main//storage, Envelope, loaded [concrete = constants.%Envelope.generic]
// CHECK:STDOUT:   %Main.import_ref.d4d: %Destroy.type = import_ref Main//storage, loc11_5, loaded [symbolic = @T.as_type.as.Stored.impl.%Destroy.facet (constants.%Destroy.facet.ed5)]
// CHECK:STDOUT:   %Main.import_ref.0e5: @T.as_type.as.Stored.impl.%T.as_type.as.Stored.impl.Store.type (%T.as_type.as.Stored.impl.Store.type.eb3) = import_ref Main//storage, loc12_29, loaded [symbolic = @T.as_type.as.Stored.impl.%T.as_type.as.Stored.impl.Store (constants.%T.as_type.as.Stored.impl.Store.31f)]
// CHECK:STDOUT:   %Stored.impl_witness_table = impl_witness_table (%Main.import_ref.d4d, %Main.import_ref.0e5), @T.as_type.as.Stored.impl [concrete]
// CHECK:STDOUT:   %Main.import_ref.fdf: @Envelope.%Envelope.Make.type (%Envelope.Make.type.406) = import_ref Main//storage, loc17_25, loaded [symbolic = @Envelope.%Envelope.Make (constants.%Envelope.Make.94e)]
// CHECK:STDOUT:   %Core.import_ref.25a: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.a6e) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.dfb)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table.e5f = impl_witness_table (%Core.import_ref.25a), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %Hold.decl: %Hold.type = fn_decl @Hold [concrete = constants.%Hold] {
// CHECK:STDOUT:     %t.param_patt: %pattern_type.47e = value_param_pattern [concrete = constants.%t.param_patt.d03]
// CHECK:STDOUT:     %t.patt: %pattern_type.47e = wrapper_binding_pattern t, %t.param_patt [concrete = constants.%t.patt.360]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %t.param: %Tracked = value_param call_param0
// CHECK:STDOUT:     %Tracked.ref.loc13: type = name_ref Tracked, file.%Tracked.decl [concrete = constants.%Tracked]
// CHECK:STDOUT:     %t: %Tracked = wrapper_binding t, %t.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @Hold(%t.param: %Tracked) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %owner.var: ref %Envelope.700 = var_storage %owner.var_patt
// CHECK:STDOUT:   %Envelope.ref.loc14_41: %Envelope.type = name_ref Envelope, imports.%Main.Envelope [concrete = constants.%Envelope.generic]
// CHECK:STDOUT:   %Tracked.ref.loc14_50: type = name_ref Tracked, file.%Tracked.decl [concrete = constants.%Tracked]
// CHECK:STDOUT:   %Stored.facet.loc14_57: %Stored.type = facet_value %Tracked.ref.loc14_50, (constants.%Stored.impl_witness.198) [concrete = constants.%Stored.facet]
// CHECK:STDOUT:   %.loc14_57: %Stored.type = converted %Tracked.ref.loc14_50, %Stored.facet.loc14_57 [concrete = constants.%Stored.facet]
// CHECK:STDOUT:   %Envelope.loc14_57: type = class_type @Envelope, @Envelope(constants.%Stored.facet) [concrete = constants.%Envelope.700]
// CHECK:STDOUT:   %.loc14_58: %Envelope.Make.type.121 = specific_constant imports.%Main.import_ref.fdf, @Envelope(constants.%Stored.facet) [concrete = constants.%Envelope.Make.f7e]
// CHECK:STDOUT:   %Make.ref: %Envelope.Make.type.121 = name_ref Make, %.loc14_58 [concrete = constants.%Envelope.Make.f7e]
// CHECK:STDOUT:   %t.ref: %Tracked = name_ref t, %t
// CHECK:STDOUT:   %Envelope.Make.specific_fn: <specific function> = specific_function %Make.ref, @Envelope.Make(constants.%Stored.facet) [concrete = constants.%Envelope.Make.specific_fn]
// CHECK:STDOUT:   %.loc14_3.1: ref %Envelope.700 = splice_block %owner.var {}
// CHECK:STDOUT:   %Envelope.Make.call: init %Envelope.700 to %.loc14_3.1 = call %Envelope.Make.specific_fn(%t.ref)
// CHECK:STDOUT:   assign %owner.var, %Envelope.Make.call
// CHECK:STDOUT:   %.loc14_37.1: type = splice_block %Envelope.loc14_37 [concrete = constants.%Envelope.700] {
// CHECK:STDOUT:     %Envelope.ref.loc14_21: %Envelope.type = name_ref Envelope, imports.%Main.Envelope [concrete = constants.%Envelope.generic]
// CHECK:STDOUT:     %Tracked.ref.loc14_30: type = name_ref Tracked, file.%Tracked.decl [concrete = constants.%Tracked]
// CHECK:STDOUT:     %Stored.facet.loc14_37: %Stored.type = facet_value %Tracked.ref.loc14_30, (constants.%Stored.impl_witness.198) [concrete = constants.%Stored.facet]
// CHECK:STDOUT:     %.loc14_37.2: %Stored.type = converted %Tracked.ref.loc14_30, %Stored.facet.loc14_37 [concrete = constants.%Stored.facet]
// CHECK:STDOUT:     %Envelope.loc14_37: type = class_type @Envelope, @Envelope(constants.%Stored.facet) [concrete = constants.%Envelope.700]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %owner: ref %Envelope.700 = wrapper_binding owner, %owner.var
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %owner.patt: %pattern_type.de0 = ref_binding_pattern owner [concrete = constants.%owner.patt]
// CHECK:STDOUT:     %owner.var_patt: %pattern_type.de0 = var_pattern %owner.patt [concrete = constants.%owner.var_patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Destroy.facet.loc14_3.1: %Destroy.type = facet_value constants.%Envelope.700, (constants.%DestroyImpl.impl_witness.48b, constants.%custom_witness.d60edf.9) [concrete = constants.%Destroy.facet.750]
// CHECK:STDOUT:   %.loc14_3.2: %Destroy.type = converted constants.%Envelope.700, %Destroy.facet.loc14_3.1 [concrete = constants.%Destroy.facet.750]
// CHECK:STDOUT:   %Destroy.facet.loc14_3.2: %Destroy.type = facet_value constants.%Envelope.700, (constants.%DestroyImpl.impl_witness.48b, constants.%custom_witness.d60edf.9) [concrete = constants.%Destroy.facet.750]
// CHECK:STDOUT:   %.loc14_3.3: %Destroy.type = converted constants.%Envelope.700, %Destroy.facet.loc14_3.2 [concrete = constants.%Destroy.facet.750]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%owner.var)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_37.1(%self.param: ref %empty_struct_type) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_37.2(%self.param: ref %Tracked) = "no_op";
// CHECK:STDOUT:
// CHECK:STDOUT: fn @SubobjectDestroy.WithSelf.Op.loc14_3(%self.param: ref %Envelope.700) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %.loc14_3.1: ref %Slot.1b6 = as_compatible %self.param
// CHECK:STDOUT:   %Destroy.facet.loc14_3.1: %Destroy.type = facet_value constants.%Slot.1b6, (constants.%DestroyImpl.impl_witness.ab1, constants.%custom_witness.d60edf.8) [concrete = constants.%Destroy.facet.b1f]
// CHECK:STDOUT:   %.loc14_3.2: %Destroy.type = converted constants.%Slot.1b6, %Destroy.facet.loc14_3.1 [concrete = constants.%Destroy.facet.b1f]
// CHECK:STDOUT:   %Destroy.facet.loc14_3.2: %Destroy.type = facet_value constants.%Slot.1b6, (constants.%DestroyImpl.impl_witness.ab1, constants.%custom_witness.d60edf.8) [concrete = constants.%Destroy.facet.b1f]
// CHECK:STDOUT:   %.loc14_3.3: %Destroy.type = converted constants.%Slot.1b6, %Destroy.facet.loc14_3.2 [concrete = constants.%Destroy.facet.b1f]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc14_3.1)
// CHECK:STDOUT:   return
// CHECK:STDOUT: }
// CHECK:STDOUT:
